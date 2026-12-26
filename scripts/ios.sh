#!/usr/bin/env bash
# The one way to lint, format, build and test this app. CI, the Stop hook and people all use it.
set -euo pipefail
cd "$(dirname "$0")/.."

swift_files() { git ls-files -co --exclude-standard -z -- '*.swift' | while IFS= read -r -d '' f; do [ -f "$f" ] && printf '%s\0' "$f"; done; true; }

xcode() {   # xcode <destination> <xcodebuild arguments...>
  local project scheme destination=$1; shift
  project=$(find . -maxdepth 1 -name '*.xcodeproj' | head -n 1)
  [ -n "$project" ] || { echo "No .xcodeproj in $PWD" >&2; exit 1; }
  scheme=${SCHEME:-$(basename "$project" .xcodeproj)}
  xcodebuild -project "$project" -scheme "$scheme" -destination "$destination" CODE_SIGNING_ALLOWED=NO "$@"
}

case "${1:-}" in
  lint)   swift_files | xargs -0 swift format lint --strict --parallel ;;
  format) swift_files | xargs -0 swift format --in-place --parallel ;;
  build)  xcode 'generic/platform=iOS Simulator' ARCHS=arm64 -quiet build ;;
  test)
    # The last iPhone Pro listed runs the newest installed iOS. Not just any iPhone: on GitHub the last one
    # can be the iPhone Duo, where the UI test runner crashed while starting (2026-12-26).
    phones=$(xcrun simctl list devices available | grep 'iPhone' || true)
    pros=$(grep -E 'iPhone [0-9]+ Pro \(' <<<"$phones" || true)
    id=$(grep -oE '[0-9A-F]{8}(-[0-9A-F]{4}){3}-[0-9A-F]{12}' <<<"${pros:-$phones}" | tail -n 1 || true)
    [ -n "$id" ] || { echo "No iPhone simulator. Install one in Xcode > Settings > Components." >&2; exit 1; }
    # One simulator: starting copies takes longer than running these tests side by side saves.
    # GitHub sets CI. The sample speed test takes a minute there, so it only runs outside CI.
    xcode "id=$id" -parallel-testing-enabled NO \
      ${CI:+-skip-testing:PrepLogUITests/PrepLogUITests/testLaunchPerformance} test ;;
  *) echo "Usage: scripts/ios.sh lint|format|build|test" >&2; exit 64 ;;
esac

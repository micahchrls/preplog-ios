import SwiftUI

/// One brick per planned set, laid from the bottom like a wall. A filled brick is a set that's done.
struct BrickMarks: View {
    let done: Int
    let total: Int

    @ScaledMetric(relativeTo: .body) private var brick = 15.0

    static func label(done: Int, total: Int) -> String { "\(done) of \(counted(total, "set"))" }

    private var perRow: Int { total > 6 ? 3 : 2 }
    private var rows: Int { (total + perRow - 1) / perRow }
    private var height: CGFloat { brick * 0.55 }
    private var gap: CGFloat { brick * 0.15 }

    var body: some View {
        Canvas { context, _ in
            for index in 0..<total {
                let row = index / perRow
                let shift = row.isMultiple(of: 2) ? 0 : brick / 2
                let frame = CGRect(
                    x: 1 + CGFloat(index % perRow) * (brick + gap) + shift,
                    y: 1 + CGFloat(rows - 1 - row) * (height + gap), width: brick, height: height)
                let shape = Path(roundedRect: frame, cornerRadius: brick * 0.12)
                if index < done {
                    context.fill(shape, with: .style(.tint))
                } else {
                    context.stroke(shape, with: .style(Color.secondaryText), lineWidth: 1.5)
                }
            }
        }
        .frame(
            width: CGFloat(perRow) * (brick + gap) - gap + (rows > 1 ? brick / 2 : 0) + 2,
            height: CGFloat(rows) * (height + gap) - gap + 2
        )
        .accessibilityElement()
        .accessibilityLabel(Self.label(done: done, total: total))
    }
}

#Preview {
    VStack(alignment: .leading, spacing: 20) {
        BrickMarks(done: 0, total: 3)
        BrickMarks(done: 2, total: 4)
        BrickMarks(done: 5, total: 8)
    }
}

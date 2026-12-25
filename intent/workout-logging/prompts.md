# Prompts, step by step

Tick a step when it's done. Each **Session** heading is a new session. Open it in `projects/preplog-ios`, except session 2. Sessions there start in plan mode: press `Shift+Tab` before any `/studio:` command, because those write files.

## Session 1: intent (the grilling session)

- [x] **1. Intent**

```text
/studio:to-intent slug: workout-logging. Use intent/workout-logging/decisions.md as the source; where it disagrees with interview.md, decisions.md wins. Keep the gym test and the name check as open questions.
```

## Session 2: test app, opened in `projects/rep-log-spike`

- [ ] **2. Prepare the test app.** Paste your routine at the end.

```text
Get this throwaway app ready for the gym test. Read these first, and don't edit them:
- ~/ai-dev-studio/projects/preplog-ios/intent/workout-logging/gym-test.md
- ~/ai-dev-studio/projects/preplog-ios/intent/workout-logging/decisions.md (decisions 1 to 13)
- ~/ai-dev-studio/projects/preplog-ios/docs/adr/

Change only what the gym test needs:
- Name the app PrepLog.
- Make two builds: two-step (App Shortcuts) and one-sentence (Siri AI tool intent, iOS 27.3+). Both have the same name, so I install one at a time.
- Add "undo that", the one-time question for a new exercise, and the weight rules.
- Log every attempt, including failed ones, so I can compare each sentence with what was saved.
- Replace the made-up plan with my routine below.

Check Apple's current docs before using an API. Build both versions, try them in the simulator, and tell me what only a real iPhone can show. Then give me the install steps and a list of 20 sentences to say.

My routine:
<paste it here, with weights and units>
```

- [ ] **3. Do the gym test yourself**, following [gym-test.md](gym-test.md). Update the iPhone to iOS 27.3 or later first.

## Session 3: results, spec and planning PR

- [ ] **4. Results**

```text
I did the gym test. Compare every sentence with the app's log, score both builds against the pass mark in intent/workout-logging/gym-test.md, and fill in its Results section. Then tell me which version 1 we're building, and update decisions.md and ADR 0001 if the result changes them. Don't commit until I've checked it.

What I said, in order:
<paste>

The app's log:
<paste>

What annoyed me:
<paste>
```

- [ ] **5. Spec**

```text
/studio:to-spec workout-logging. Include the gym test results. Read .claude/rules/ios-design.md and turn the design choices into testable requirements. Don't push yet: I'll run /studio:architecture first.
```

- [ ] **6. Architecture**

```text
/studio:architecture for the planning PR of workout-logging. Nothing is built yet, so mark everything (planned).
```

- [ ] **7. Planning PR.** Pushing makes the interview and decisions public.

```text
Commit the intent, spec and architecture on spec/workout-logging, push the branch and open the planning PR "spec: workout logging". I know the repo is public.
```

Read the PR and merge it yourself. That is your approval of the spec.

## Session 4: tickets, on an updated `main`

- [ ] **8. Tickets.** If it says no issue tracker is set up, run `/studio:setup-matt-pocock-skills` first.

```text
/studio:to-tickets intent/workout-logging/spec.md. Make the first ticket the smallest one I can use at the gym. Show me the list before creating any GitHub issues.
```

## One session per ticket

Repeat steps 9 to 13 for every ticket. Replace `<n>` with the issue number.

**9. Plan.** Stay in plan mode.

```text
Plan issue <n>. Read the issue, intent/workout-logging/spec.md, the ADRs and .claude/rules/ios-design.md. Name the files, the order, the risks and the tests that prove it, citing R-numbers. Once I approve, create the branch <n>-<slug> and commit the plan as intent/workout-logging/plan-<n>.md.
```

**10. Build**

```text
Build the plan for issue <n> with superpowers:executing-plans, inline. Start each behaviour with a failing test. If a test looks wrong, stop and tell me. Finish by running build, lint and tests, and paste the output.
```

**11. See it work**

```text
Run the app in the simulator and show me the change working. Check the largest text size and dark mode, and check the VoiceOver labels. List what I still need to try on my iPhone.
```

**12. Review.** Two prompts, one after the other.

```text
/code-review
```

```text
Fix the real findings. Then run the studio:spec-reviewer agent on issue <n> against the spec and plan, fix any gaps, and run build, lint and tests again.
```

**13. PR**

```text
Push the branch and open a PR for issue <n> using the template, with before and after evidence. Tell me when CI is green. I'll merge it myself.
```

## After the last ticket: one session per step

- [ ] **14. Refresh the architecture**

```text
/studio:architecture. All workout-logging tickets are merged, so update the doc from the code and refresh the artifact.
```

- [ ] **15. Four-week trial.** Ask this once a week, with the CSV export attached.

```text
Here is my CSV export. Work out the share of planned days I logged this week and in total, against the release bar in decision 26 (4 weeks in a row, at least 80%). Point out anything that looks like wrong data.
```

- [ ] **16. Release**

```text
Prepare PrepLog for the App Store. First check the name in the App Store and trademark registers, before anything is uploaded, because the bundle ID can't change after that. Then check Apple's current submission requirements and give me a checklist of what's done, what you can do and what only I can do. Don't submit or upload anything.
```

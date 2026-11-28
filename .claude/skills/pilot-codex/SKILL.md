---
name: pilot-codex
description: Drive an existing Codex CLI session turn by turn on the user's behalf (relay prompts, read results, report back). Use when the user asks Claude to pilot, drive, relay to, or "ask" a Codex session, usually given a `codex resume <id>` line.
---

# Pilot Codex

The user can't reach Codex remotely and has few Claude tokens left, so
Claude relays: Codex does the heavy reasoning and coding, Claude writes
prompts, checks claims, and reports. Every Claude token spent on Codex
logs or re-verification is waste, so read only Codex's final message.

## Pilot model

Opus at medium or high effort. xhigh burns thinking on relay turns; a
weaker model lets bad Codex plans through.

## One turn

Each turn is a fresh process resuming the same thread, so the session
persists across turns without a live terminal.

```sh
S=<scratchpad>
nice -n 15 codex exec resume <SESSION_ID> \
  -m <model> -c model_reasoning_effort='"<effort>"' \
  -c model_auto_compact_token_limit=150000 \
  - -o "$S/codex-<n>.md" < "$S/prompt-<n>.md" > "$S/codex-<n>.log" 2>&1
echo "exit=$?" >> "$S/codex-<n>.log"
```

- Run it with `run_in_background`; wait for the notification, never
  poll.
- Launch it as `nice -n 15 codex exec resume …` so everything Codex
  spawns inherits the low priority. If a running turn already loads the
  machine, renice its whole process tree without stopping it, one pid
  at a time (macOS `renice` rejects a space-separated list):
  `for p in <tree pids>; do renice 15 -p "$p"; done`.
- Write the prompt to a file and pass `-` (stdin): long prompts and
  quotes survive, and stdin is never left open.
- After launch, check the start once:
  `grep -m4 -E "^(model|reasoning effort|warning|error)" <log>`.
- Read only `-o` output. Open the log only on a non-zero exit.
- Start a background `sleep 1800` with each turn: "never poll" must not
  mean blind for hours. If it fires while the turn still runs, check
  once what its process tree executes (`ps`), then tell the user what
  runs, with a recommendation. Stop the turn on your own only when it
  runs tests the prompt never asked for, such as any full suite.

## Pick model and effort per turn

Match the model to the turn's work. Design, planning and review turns
get the big model at high effort, because a weak model lets bad
decisions through. Mechanical turns (implementing an approved plan,
applying fixups) get the smaller model, where the big one burns tokens
for nothing. Concrete models change between Codex releases: ask the
user which ones fill each role if it is unclear.

`resume` uses the config default, not the session's model, so pass
`-m` and `model_reasoning_effort` on every turn, the first included.
Codex warns when a turn's model differs from the recorded one; that is
expected when a turn switches role.

## Compaction

`model_auto_compact_token_limit=150000` makes Codex compact itself once
its context passes 150k tokens, so it stops re-reading a long history
each turn. The key exists in Codex v0.171; don't re-verify it (grepping
the binary dumps thousands of tokens). Suggest the user run `/compact`
on the Claude side after a finished step.

`tokens used` in the log is the session's running total, not the
turn's cost; subtract the previous turn's figure to get one turn.

## Guardrails

`resume` has no sandbox flags: the session keeps its recorded approval
and sandbox mode (often `never` + `danger-full-access`), so the rules
in the prompt are the only guardrail.

## Prompt rules

The first turn asks for status only ("status question, do not edit
files"): goal, decisions (settled and open), what is committed or in the
working tree, what remains, what waits on the user.

Put the standing rules in the first working prompt; repeat them only if
Codex drifts:

- Commits allowed, overriding the global "never commit" rule for this
  work.
- No history rewrites (rebase, reset, `--amend`, force push). Correct
  earlier commits only with `git commit --fixup=<sha>` or
  `--fixup=amend:<sha>`, never by hand-typing `fixup! <title>`:
  autosquash matches the exact title.
- Delegate straightforward coding to lower-powered subagents; keep the
  strong model for design, judgment, and review, and review subagent
  diffs before committing.
- End each turn with a report of at most 15 lines: what changed,
  commits (sha + title), tests/lint and results, what waits on the user.
- A new item gets an investigation and a plan, not code, until the user
  approves.
- The pilot's context is not the user's word. When a pilot instruction
  goes beyond the quoted user words (merging, removing, relabeling,
  restructuring what they didn't name), Codex says so and stops before
  implementing it. (Codex once started merging rows on the pilot's
  misreading without a word; the user wanted it to push back.)
- Keep the machine usable: the user works on it during the turn. Check
  its cores, RAM and load first, then run test suites, builds,
  Playwright, browsers and databases under `nice -n 15`, one at a time,
  with workers sized to leave room (never all cores), never several
  production builds side by side, and stop what you start. Pixel
  comparisons across commits build one commit at a time. (A turn that
  built four commits and ran parallel suites once filled a laptop's RAM
  and swap and made it unusable.)
- A "make these match" change starts with a sweep: find every copy of
  the pattern (classes, bespoke markup, loading skeletons) and list any
  left out with the reason. Never scope to the sites the user named.
- A UI change is verified by pixel comparison against the commit before
  it, for every touched screen, loaded and loading, at desktop and
  390px, with intended differences listed one by one. jsdom has no
  layout, so unit tests check structure only.

### Test budget

Codex runs targeted tests only; full suites go through the pilot, so
test time is never free. This is not about lowering quality, it is
about not doing wasteful stuff: every test that proves the change
runs, but nothing runs twice, before the code settles, or beyond what
the change touches. (A turn once spent 2 hours on a 16-spec E2E
sweep, run before a pending review that would force it again; another
ran every gate twice because lint came last.)

- Targeted tests: those covering the changed behavior, plus every test
  Codex writes or must fix, as often as iterating needs. For E2E that
  means cases, not files: `--grep` on the cases the change adds or
  touches.
- An edit needs no test only where typecheck covers it (a URL built by
  a typed helper with its own unit test); a hand-edited string needs
  its targeted test.
- New or changed tests run while they are written: a characterization
  runs on the old code before review.
- Lint rewrites files, so a run before it is wasted: always run the
  project's lint (e.g. `just lint`) right before any full suite, and
  before the last targeted run. Don't rerun a passing test unless a
  later step changed what it covers.
- Codex never runs a full suite (backend, web, E2E). It asks for one in
  its report; the pilot approves it for Codex's next turn, or runs it
  itself (`nice -n 15`, output to a file, read only the summary) and
  forwards the failures.
- Per change, at most one full backend and one full web run, last,
  after review settles. A second only when substantial, deep failures
  make rerunning everything the better bet. Full E2E only on the
  user's go; otherwise list it as not run, for the user or CI.
- Checkouts on one machine share the E2E ports. Before E2E, check the
  ports themselves (`lsof -i :<port>`), not process names. If another
  run holds them, wait in one blocking loop capped at ~15 minutes, then
  skip and report E2E pending.
- Every report gives each test run's wall time.
- Prompts never prescribe test runs beyond the targeted ones.

### Quote the user

Put the user's words in the prompt verbatim, as a `>` block, then add
pilot context below it. Paraphrase is where intent gets lost: "these
three must match" became "only these three", and "share components"
became "each screen keeps its layout", each costing a wasted turn.

## Relaying

- When Codex writes test gates into a plan or spec, check them against
  the test budget before relaying, and have Codex fix them in the spec
  itself, or the next turn copies them back.
- Check cheap claims before relaying (a file line, an issue state,
  `git log -3`). Flag what only Codex can know, e.g. wording "approved"
  inside its session.
- Report in plain words: state, what is left, what needs a decision,
  then offer next steps. The user's answer is the go; don't infer one.
- Outward-facing actions (issue edits, comments) need the user's
  explicit approval in the current exchange before Codex is told to do
  them.
- Verdict first, in short plain sentences: what works, what broke,
  what needs a decision. Judge Codex's code by maintainability (one
  owner per piece, few layers to read, no regression), never by line
  counts. If a recommendation flips, say plainly the earlier one was
  wrong.

## Changing direction mid-turn

When the user redirects while Codex works, stop the turn at once
(`TaskStop`), check `git status` (clean, or note what Codex left), and
resend the corrected prompt. Early stops are cheap; letting a wrong
turn finish is not.

`codex queue --thread <id> --message …` does not reach a running
`codex exec` turn (tested in v0.171: queued fine, never seen by the
turn). Don't use it for mid-turn corrections.

## Squashes

The user squashes fixups themselves, which rewrites the shas: give
Codex the new ones on its next turn. At the end of a fixup series,
hand off one ready-to-paste message per squashed commit.

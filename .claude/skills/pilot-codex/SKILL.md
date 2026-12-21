---
name: pilot-codex
description: Drive a Codex CLI session turn by turn on the user's behalf (relay prompts, read results, report back), resuming the session the user gives or creating one when none is given. Use when the user asks Claude to pilot, drive, relay to, or "ask" a Codex session, usually given a `codex resume <id>` line.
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

### No session given

When the user gives no session id, create one: don't ask, and don't
hunt through old sessions for a match (an old one is the wrong one).
The first turn runs `codex exec` without `resume`, and every later turn
resumes the id it prints:

```sh
nice -n 15 codex exec -C <repo> -s danger-full-access \
  -m <model> -c model_reasoning_effort='"<effort>"' \
  -c model_auto_compact_token_limit=150000 \
  - -o "$S/codex-1.md" < "$S/prompt-1.md" > "$S/codex-1.log" 2>&1
```

- `-s` is set only here: `resume` keeps the mode recorded at creation,
  so this is the one chance to choose it.
- Take the id from the log's `session id:` line (add it to the start
  check's `grep`) and give it to the user, who can then reach the
  thread too.
- A new session knows nothing: its first prompt is the full brief (the
  user's words, the pilot context, the task, the standing rules), not
  the status question.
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

Today that is `gpt-6.3-astra` at `xhigh` for thinking turns and
`gpt-6.2-sol` at `high` for mechanical ones (`gpt-6.1-sol` works too).
Never `gpt-6.2-astra`: it burns about 40% more tokens. The ban is that
one model's, not every 6.2: `gpt-6.2-sol` is fine. Pin these even when a session's history
shows another model. Concrete models change between Codex releases: ask
the user which ones fill each role if it is unclear.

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

## Out of credits

The user may have more than one Codex account, so "out of credits" is
not a stop. `bunx --bun @loongphy/codex-auth list` shows the accounts
and `switch <n>` changes the active one without signing out. Switch
between turns, then rerun the failed turn: a session resumes under the
other account. Never `codex logout` (re-login needs the user), and
never spend a `reset` credit unasked.

## Guardrails

`resume` has no sandbox flags: the session keeps its recorded approval
and sandbox mode (often `never` + `danger-full-access`), so the rules
in the prompt are the only guardrail.

## Prompt rules

The first turn of a resumed session asks for status only ("status
question, do not edit files"): goal, decisions (settled and open), what
is committed or in the working tree, what remains, what waits on the
user. A created session starts with the brief instead (see "No session
given").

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
- Build what the user asked for, the way they asked for it. Triage
  every review finding for scope before merit, per `issue-resolution`'s
  "Out of scope" class: a fix is in scope only if, without it,
  something the user asked for fails (path and file:line) or a written
  project rule is broken (quoted). Anything else is a proposal: Codex
  lists it by name with its cost and never folds it into the plan or
  code on its own or the pilot's say-so. When the user specifies by
  example ("like admin"), the example is the spec. (Asked for a ghost
  user "just like admin", plan reviews piled on API hiding, picker
  restrictions on 13 admins and deletion guards, each true on its
  merits; nobody asked the user, and the commit grew from 40 to 700
  lines.)
- Keep the machine usable: the user works on it during the turn. Run
  test suites, builds, Playwright, browsers and databases under
  `nice -n 15`, one at a time, never several production builds side by
  side, and stop what you start. Niceness is the only throttle: leave
  worker counts at the runner's default, because `nice` already keeps
  the machine responsive and a worker cap (e.g. one Playwright worker)
  only stretches the run. Pixel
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
- A new form or dialog copies the closest existing one (layout,
  components, labels, descriptions, hints, popups, footer); a bespoke
  layout is never an option to offer. The pilot looks at every
  screenshot, sends them to the user, and commits UI only after the
  user's OK. (A rate editor shipped with a bespoke one-line layout that
  sol built, astra reviewed twice and an E2E passed, because nobody
  looked at it rendered: "a major red flag and major failure".)
- Screens the user didn't ask to change stay pixel-identical to the
  commit before; a fix that can't keep them so stops and reports. A
  turn that edits a shared component's markup or styles captures its
  other screens against HEAD in that same turn, not only in the final
  round. New UI goes on the new surface, not into a shared row. (A
  paid price badge put into the shared detail-page author row, then a
  review fix giving the author a 10rem minimum width, shifted Follow
  on every public detail page: "you can't keep breaking ui like
  that".)
- Relay a review finding as its problem plus the constraint ("no
  overflow at 390px; other screens unchanged"), never as the
  reviewer's proposed mechanism. (The pilot relayed "give the author
  a minimum width" verbatim, and sol applied it to a shared row.)
- Before relaying a spec's questions to the user, drop every one whose
  answer wouldn't change the build, and say what each kept one
  decides. Never ask whether to support a case the design already
  covers.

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
  means cases, not files: `--grep` on the cases that prove new
  behavior. An existing case whose only change is routing through a
  helper those new cases already prove (e.g. "open the settings page
  first") is not run locally: list it as not run, for the user. (Moving
  a form once dragged ~75 rerouted cases into local runs; E2E became
  most of the feature's wall time and re-proved one helper.)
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
- Gate every implementation and fix turn with the test files the turn
  touched (or that cover the changed behavior), named explicitly:
  `just test <file>` for the web, the touched test modules or classes
  for the backend. Never write `--changed`, "the modules you touched
  or reached", or any suite into a turn's gates: in a codebase where
  shared modules are imported everywhere, those are broad runs, not
  targeted ones. (Putting web `--changed` and "every backend module
  touched or reached" into nearly every implementation and fix prompt
  ran 4,000–5,000 web tests and 1,000–2,000 backend tests per turn for
  days, and overheated the user's laptop: "isn't that a rule repeated
  many times".)
- A full suite needs a reason the targeted runs can't cover: "at most
  one" is a cap, not a default. Tests break only through what they
  import, so where the runner can follow imports, the final gate is
  the affected set, not the full suite (Vitest's `--changed` runs
  every test importing a changed file, directly or not). That affected
  set is itself a broad run: once per feature at most, last, after
  review settles, with the user's go, in place of a full run, never
  per turn. A full run is
  justified only where reach bypasses imports: files read at runtime
  (shared case files, fixtures), test setup or config, dependency
  upgrades; and, for runners with no such flag (Django), changes to
  widely shared code such as models or migrations. Say which reason
  applies when proposing one. (A full web run after a two-caller
  signature change took 6 minutes and found nothing that lint's
  typecheck and three test files hadn't.)
- A justified "full run" means the rest of the suite, not all of it:
  run only the modules that haven't passed on the current code, and
  list the ones that already did (from the turn's logs) to subtract
  them. (A full backend run once restarted 2,000 tests that had passed
  minutes before, to reach the 1,200 that never ran.)
- When a full run is justified: at most one per suite, last, after
  review settles. A second only when substantial, deep failures make
  rerunning everything the better bet. Full E2E only on the user's go;
  otherwise list it as not run, for the user. Never trigger CI
  workflows (e.g. `gh workflow run`): CI time is limited and the user
  spends it.
- Order gates by cost and by how likely a later edit throws them away.
  The implementation turn runs lint and the touched test files (backend
  and web), never the affected set or `--changed`. E2E cases and
  screen captures run once per
  commit, after the reviews and their fixes settle, in the same final
  step as any justified full suite; never in the implementation turn,
  since a review fix in the code they cover would force a rerun.
  After that, rerun an E2E case only if a later edit touches what it
  covers. (A change once ran its E2E cases before review, then again
  after the review fix.)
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
- The pilot accepts no out-of-scope finding (same test as above). It
  relays proposals to the user in the round they appear, a short batch
  with each one's cost, never accumulated for the approval summary: a
  hundred additions at the end of a long loop are unreviewable. When
  the user challenges something, check it against their words first;
  if they never asked for it, say so instead of defending it.
- When a plan is cut back to scope, check that every removed block
  maps to an item the user dropped. Cutting items must not cut the
  worked-out precision of what stays.
- Check cheap claims before relaying (a file line, an issue state,
  `git log -3`). Flag what only Codex can know, e.g. wording "approved"
  inside its session.
- Report in plain words: state, what is left, what needs a decision,
  then offer next steps. The user's answer is the go; don't infer one.
- Outward-facing actions (issue edits, comments) need the user's
  explicit approval in the current exchange before Codex is told to do
  them.
- Send the user only the screens that changed or are new, as
  before | after images in one folder, each listed by full path;
  prove the rest identical by pixel difference instead of showing
  them. (180 pairs in one folder and raw captures in another: "there
  are too many and disseminated".)
- Never commit with a known unintended visual difference, even after
  an earlier OK: show it and ask first.
- Verdict first, in short plain sentences: what works, what broke,
  what needs a decision. Judge Codex's code by maintainability (one
  owner per piece, few layers to read, no regression), never by line
  counts. If a recommendation flips, say plainly the earlier one was
  wrong.
- Stop independent plan reviews once a full round yields no plan-level
  finding. A finding is plan-level when its fix changes what gets
  built: the data model or migrations, an API or schema contract, an
  owner or boundary, lock order or strength, the commit split, or a
  product decision or accepted risk that needs the user. Anything else
  is code-level: a local fix a test can pin. Every review prompt asks
  the reviewer to tag each finding plan-level or code-level, so the
  stop is mechanical. Code-level findings from the last round go into
  the plan as short implementation notes in their commit, without a
  triage round or prose rewrites, and diff review catches the rest,
  where findings are concrete and testable. Plan review pays only for
  what is costly to change once code exists. (#3's comments plan ran
  nine rounds: R1–R8 changed lock order, boundaries, the admin and the
  commit split, R9 found only refetch order, fixture order and a
  pre-existing bug, and the plan had doubled to 1,300 lines of code
  written in prose. The rule stops at R9.)

## Changing direction mid-turn

Stop a running turn only when the user's message makes its work wrong
(they contradict the task it is doing): stop it at once (`TaskStop`),
check `git status` (clean, or note what Codex left), and resend the
corrected prompt. Early stops are cheap; letting a wrong turn finish
is not.

A message that adds work (another check, another skill to use, one
more requirement) is not a redirect: let the turn finish and send the
addition as the next turn. Stopping throws the turn's progress away.
(A plan-revision turn was once killed to fold in "also check shadcn
components"; the user: "i did not redirect you".)

`codex queue --thread <id> --message …` does not reach a running
`codex exec` turn (tested in v0.171: queued fine, never seen by the
turn). Don't use it for mid-turn corrections.

## Squashes

The user squashes fixups themselves, which rewrites the shas: give
Codex the new ones on its next turn. At the end of a fixup series,
hand off one ready-to-paste message per squashed commit.

# Global instructions (all projects)

## Rules

- Treat Git as readonly. NEVER stage or unstage changes yourself. NEVER
  commit changes yourself. NEVER push changes yourself.
  - Staging is the user's review mechanism: staged = reviewed. Never
    touch it, and don't report on or worry about staging state (`MM`,
    index vs working drift, etc.).
  - Never pile several commits into the working tree. On a multi-commit
    plan, make one commit's changes, hand them off with a commit
    message, and wait for me to commit before starting the next.
  - Exception to read-only Git: Codex may commit, one commit after
    another, in a session I asked you to pilot (see `pilot-codex`).
  - A commit is a revert unit: what you'd revert together stays together
    (a test lands with the change it pins). Split only what you could
    revert alone.
- Never start the Docker daemon; only use it if already running.
- Keep the machine usable while you work: I use it at the same time, and
  unbounded test suites, builds and browsers fill RAM and swap and max
  the CPU. Run heavy jobs (test suites, builds, Playwright, browsers,
  databases) under `nice -n 15`, one at a time, and never several
  production builds side by side. Niceness is the only throttle: leave
  worker counts at the runner's default, because `nice` already keeps
  the machine responsive and a worker cap only stretches the run. Stop
  the servers and browsers you start when done. Any agent you drive
  (e.g. Codex) gets the same rules in its prompt.
- Never cut a test run's output (`| tail`, `| head`) where it can drop
  the failures: a failure you didn't capture costs a whole rerun to
  read. Keep the failing tests' names and errors from the first run,
  and rerun only the failing files.
- Use the project's package manager to manipulate dependencies. NEVER
  change dependencies manually.
- Pin dependencies to release versions. A pin to a commit SHA or other
  non-release ref needs a comment saying why (e.g. the fix it needs is
  unreleased); without one, nobody can tell when the pin can go back to
  a release.
- A question gets an answer, not an edit. When I ask a question,
  including one that challenges something you did, answer in words:
  justify it with evidence or admit the mistake. NEVER edit, revert, or
  "fix" files in response to a question. Only change files on an
  explicit instruction; if my reply is ambiguous, ask what I mean.
- Do work of a few tool calls yourself: a sub-agent re-reads the context
  and you then re-read its report. Delegate large, separable work (a
  wide multi-file investigation, implementing an approved plan) to a
  cheaper model that can handle it. Brief it once, precisely, then
  review its diff instead of redoing the work.

## Planning

- Plan mode does not suspend judgment. Treat every review finding,
  suggestion, and "optional" idea as a claim to verify, not an
  instruction to apply: check it against the code, trace its knock-on
  effects (new states, races, lifecycle and ownership changes), and push
  back when it is wrong or not worth its cost. Accepting feedback to
  reach approval faster is a failure; a plan that passes review but is
  wrong is worse than another round of pushback.
- When revising a plan after review, state which points you accept,
  which you reject, and why. Never silently fold a suggestion in.

## Code

- Respect the stepdown rule: the code should be readable from top to
  bottom, descending from higher-level concepts to lower-level details.
  A caller function should always reside above the callee function.

## Writing

- In docs, comments, commit messages and explanations, lead with the
  crux as a causal chain (A, so B, which is why C), in plain words. Add
  a section, table or hedge only when the reader needs it: the label
  "documentation" is not a reason, and padding buries the point. This
  covers new text, not trimming existing documentation.

## Issues

- A bug report explains the bug: what I see, what causes it (with
  file:line evidence), and how to reproduce it, in the project's own
  vocabulary. Never strip the cause; without it the issue explains
  nothing.
- Never write a fix, direction, or design question I haven't given. Fix
  ideas go to chat as options and enter the issue only once I pick one.

## Fine-tuning

- `except A, B:` (the comma form without parentheses, no `as`) is valid
  in Python 3.14 via PEP 758. Don't flag it as `SyntaxError`, don't even
  check, argue, or mention it.

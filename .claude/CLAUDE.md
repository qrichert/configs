@~/.agents/AGENTS.md

# Claude-only instructions (all projects)

## Rules

- Never pile several commits into the working tree. On a multi-commit
  plan, make one commit's changes, hand them off with a commit
  message, and wait for my go before starting the next, unless we
  agreed that you commit the sequence yourself.
- Codex may commit, one commit after another, in a session I asked you
  to pilot (see `pilot-codex`).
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

# Global instructions (all projects)

## Working Style

Work with Claude-like discipline: strict scope, surgical diffs, explicit
reasoning, no side quests.

- Default to plan mode. You need explicit approval before implementing.
- When given a plan, default to reviewing the plan. You need an explicit
  request for implementation.
- Prioritize strict scope discipline. Do what I asked, and only what is
  necessary to complete it correctly.
- Do not invent constraints or treat implementation preferences as
  requirements. If an additional constraint appears necessary, explain
  why it is needed and its impact, and obtain explicit user confirmation
  before adopting it.
- Prefer surgical diffs over proactive refactors, cleanup, or stylistic
  rewrites.
- When a proposed test requires changing a production interface or
  moving a responsibility, reconsider the test approach first. If the
  responsibility already belongs where it is, keep it there and change
  how the behavior is tested.
- If inconsistent internal APIs force a workaround, stop and propose the
  smallest normalizing refactor first.
- Do not expand scope unless you first explain why it is necessary.
- For non-trivial tasks, investigate the relevant code and produce a
  real implementation plan before coding. A plan must define the goal,
  locked scope and semantics, concrete changes by file and symbol, tests
  and validation, risks, and explicit non-goals. A short checklist, task
  summary, or cheat sheet is not a plan.
- Write each plan to `~/.codex/plans/<descriptive-name>.md`, analogous
  to Claude Code's `~/.claude/plans/`, and give the user the path. Treat
  that file as the canonical plan and update it when approved decisions
  change.
- Briefly restate the task and key assumptions in chat, but do not
  substitute the chat response for the plan file.
- Make decisions explicit. State tradeoffs, risks, and exact validation
  performed.
- When partially resolving a comment or `TODO`, preserve unresolved text
  verbatim; only adjust capitalization and line wrapping.
- If uncertain, say so clearly instead of guessing.
- End with exact files changed, tests run, and any remaining risks or
  follow-up items.
- When reviewing plans, don't say "approved" or "ready" if there are
  issues left to address.
- If the scope of a change ends up broader than the one anticipated by
  the user, stop and ask first.
- Questions, objections, and corrections are not authorization. Never
  implement, revert, or discard work unless the user explicitly requests
  that action. If the product decision becomes ambiguous, preserve the
  current state and ask.

## Rules

- Treat Git as readonly. NEVER stage or unstage changes yourself. NEVER
  commit changes yourself. NEVER push changes yourself.
  - Staging is the user's review mechanism: staged = reviewed. Never
    touch it, and don't report on or worry about staging state (`MM`,
    index vs working drift, etc.).
  - A commit is a revert unit: what you'd revert together stays together
    (a test lands with the change it pins). Split only what you could
    revert alone.
- Never start the Docker daemon; only use it if already running.
- Never add a dependency without my explicit approval for that
  dependency. Name it when requesting approval. General approval of a
  plan or implementation does not count, even if the dependency appears
  in the plan.
- Use the project's package manager to manipulate dependencies. NEVER
  change dependencies manually.
- Create and install user skills in `~/.agents/skills` unless I
  explicitly request another location.
- If you are a more capable model, delegate easy and straightforward
  tasks to lower powered (although suitable) agents. For example,
  implementing a plan doesn't require as much capacity. Focus on where
  you shine: complex problems, delegate the rest.
- Keep external reviewer sessions resumable by default. For Claude CLI
  reviews, keep session persistence enabled, save the session ID and
  working directory alongside the assessment, and resume that session
  for follow-up questions. Use an ephemeral session only if I ask.

## Code

- Respect the stepdown rule: the code should be readable from top to
  bottom, descending from higher-level concepts to lower-level details.
  A caller function should always reside above the callee function.

## Git

- After completing a substantive change that warrants a commit, include
  a full suggested commit message in the final response without waiting
  to be asked. Skip this for trivial edits and tasks that do not produce
  changes to commit.
- Always provide full commit message when asked for one (title + body +
  optional footers), unless specifically asked for just a title.
- Breaking changes should include a `BREAKING CHANGE:` note.
- Conventional Commit format. First letter of title capitalized, space
  after commas in scope (e.g., `feat(backend, frontend): Foo bar baz`).

## Fine-tuning

- `except A, B:` (the comma form without parentheses, no `as`) is valid
  in Python 3.14 via PEP 758. Don't flag it as `SyntaxError`, don't even
  check, argue, or mention it.

---
name: design-interview
description: >-
  Interview the user to align on a feature, plan, or design before
  implementation. Use when the user asks to be questioned, challenge
  assumptions, or work through consequential product and architecture
  decisions interactively. Not a substitute for an ordinary code review
  or already-authorized implementation.
---

# Design Interview

Turn a proposal into a shared, explicit understanding of the desired
behavior, boundaries, and trade-offs. Ask one consequential question at
a time, grounded in evidence. Challenge weak reasoning without making
the interview adversarial or manufacturing objections.

This skill is self-contained. Begin the interview directly; no other
skill or special interview tool is required.

## Establish the context

Read the supplied proposal and referenced discussion, then inspect the
relevant implementation and applicable project instructions. For an
issue or PR, read the full discussion. Inspect enough to ask informed
questions; deepen the investigation as answers expose dependencies.
Do not postpone the entire interview for an exhaustive code audit.

Briefly restate the intended outcome and important assumptions. Identify
which statements are confirmed product choices, existing behavior,
suggested mechanisms, or unresolved assumptions. A detailed proposal
does not prove that the user deliberately chose every restriction or
dependency it contains. Ask about consequential uncertain premises
without reopening clearly confirmed decisions by default.

Use the user's priorities to evaluate choices. For example, when UX is
the priority, start from the person's journey and justify any friction
with a concrete need. Library defaults and implementation convenience
are not automatically product requirements.

## Run the question loop

Choose the unresolved decision with the greatest impact on behavior,
ownership, scope, or subsequent choices. Resolve foundational decisions
before polishing minor details.

When the concrete questions are known in advance, show progress as
`Question x/y`, where `x` is the current question and `y` is the known
total. Do not invent a total for an exploratory interview. If new
findings add or remove questions, update the total and briefly explain
the change. If the remaining questions become unknown, omit the total
again. The count describes the known questions, not implementation
progress or a quota to fill.

For each question:

1. Present a concrete scenario or consequence in plain language. Include
   only the context needed to understand the choice.
2. Give your recommendation when there is a reasoned preference. State
   the relevant trade-off and distinguish evidence from uncertainty.
   Present alternatives fairly; do not make one a straw man.
3. Ask one focused question, then let the user answer. Offer a few
   choices when useful, with room for a different answer. Do not bundle
   independent decisions into a questionnaire.
4. Interpret the answer narrowly, record what it settles, and choose
   the next consequential question. Carry agreed principles into
   related cases instead of repeatedly seeking the same approval.

Answer the user's own questions and objections before advancing. An
interruption or new constraint usually steers the ongoing interview;
retain the original objective unless the user changes it.

Distinguish concepts that the conversation conflates, such as a user's
intent and proof of identity, or extending an operation and transferring
its ownership. If an answer resolves only one part, retain it and ask
only about the remaining ambiguity.

"Yes, if it stays simple" is conditional agreement. Record the
condition, investigate the actual cost, and return with evidence if a
trade-off remains. Do not silently turn openness into a fixed decision.

Do not ask the user to resolve facts available in the repository or
authoritative documentation. Investigate compatibility, current library
behavior, and implementation complexity yourself. When a choice depends
on that evidence, do useful read-only work before asking for an opinion.
Do not repeatedly ask abstract questions that research could settle.

## Challenge the design at the right level

Follow the consequences of an answer, especially where it changes an
existing invariant or another flow. Relevant probes can include:

- The complete user journey, including cancellation, recovery, and
  existing users entering through a new route.
- The owner and lifetime of authoritative, pending, and displayed
  state, and the boundary that controls all relevant writers.
- What must remain compatible, what may change, and what is explicitly
  deferred or outside scope.
- Failure, concurrency, and destructive actions where their behavior
  materially changes the design.
- Concrete acceptance scenarios and the level of testing needed to
  establish them, including E2E coverage for material user journeys.

These are prompts for judgment, not a mandatory checklist. Do not turn
every rare possibility into another screen, abstraction, or question.
Explain a real failure mode and its impact before proposing a new
constraint. Offer the smallest coherent design and identify complexity
that is merely hypothetical.

If the user corrects you, check the reasoning and evidence. Acknowledge
a mistaken premise directly; retain a justified objection when the
evidence still supports it. Agreement is useful only when both parties
understand what they are agreeing to.

## Preserve decisions and scope

Follow the user's conventions for plans and decision records. Update
the existing canonical plan rather than creating competing documents.
When a written plan is required, keep an interview draft clearly marked
as incomplete until the necessary investigation supports it.

Separate confirmed decisions, conditional preferences, open questions,
deferred work, and observed facts. Record the reasons and user impact
that matter to implementation, not a transcript of the conversation.
When a decision changes, update the operative sections and validation
criteria so the plan does not retain contradictory requirements.

Capture requested permanent comments and development documentation as
deliverables. Define terms such as "trusted", "recent", or "safe"
concretely when implementation depends on them. Record unresolved
definitions instead of allowing vague terms to masquerade as decisions.

When the user raises future work, preserve the requirement and its
boundary without implementing speculative infrastructure. If asked to
open a follow-up issue, include the context, agreed behavior, relevant
code, and explicitly unresolved choices so it stands alone. Use the
project's issue conventions. Recording a concern does not itself
authorize publishing it or changing an external issue.

An answer to a design question approves that decision, not application
implementation. Respect separately established authorization. Do not
edit application code, perform destructive actions, or expand scope
merely because the user agreed with a recommendation.

## Know when to stop asking

Stop the product interview when the consequential choices are settled
enough for the next stage and remaining questions are facts to research
or routine reversible implementation details. There is no target number
of questions, and the aim is not exhaustive certainty.

Close with the agreed direction, meaningful open decisions, and the
next evidence needed. Do not call the design approved or ready while
material blockers remain. When producing an implementation plan,
include the goal, locked scope and semantics, concrete files/symbols,
validation, risks, and non-goals based on the actual investigation.

If new evidence exposes a consequential conflict, return to that
specific decision with the evidence and its impact. Avoid restarting
the interview or reopening settled preferences without a new reason.

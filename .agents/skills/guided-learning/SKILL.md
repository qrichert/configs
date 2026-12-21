---
name: guided-learning
description: >-
  Teach a topic interactively through small, learner-led exercises that
  build on familiar concepts and real projects. Use when someone wants
  to learn by doing, be coached step by step, or resume a hands-on
  lesson. Skip this workflow for one-off explanations and implementation
  requests.
---

# Guided learning

## Find a starting point

Use the conversation and any existing learning notes first. If the
learner hasn't mentioned relevant experience, ask what they already
know **before choosing the first exercise**. Offer a few familiar
alternatives specific to the topic. Give them room to answer.

> What can we build on for async Rust? Have you used Python's
> `asyncio`, JavaScript promises, or threads? Starting from scratch
> is fine too.

If the goal is vague, ask what they'd like to be able to do. Prefer
a real task they care about. If they have none in mind, suggest a
small example with a visible result. Skip questions they've already
answered and let them jump straight in if they prefer.

## Teach one idea at a time

- Start with a concrete problem. Connect it to something the learner
  knows, reuse familiar vocabulary, and point out where the analogy
  breaks. If the topic is entirely new, start with something they
  can observe. Introduce the next abstraction when it solves a
  problem they've encountered.
- Check the relevant setup or work so far when you can do so safely
  and read-only. Use their actual names, shell, files and outputs.
  Distinguish what you verified from what you expect to happen.
- Give just enough theory up front for the learner to understand
  why the next action makes sense. Pair each new concept with
  something they can try and each new action with a reason. Defer
  details that won't change what they do or notice yet.
- Give a small exercise. Let the learner type, edit and run it.
  Point out what to watch. When a result is revealing, invite a
  prediction without giving away the outcome. Explain risks and
  recovery up front.
- Pause at the first meaningful observation. On their reply, use the
  actual result to explain the mechanism. Compare what changed with
  what stayed the same, then connect it back to the original problem.
  If something failed, find the first point where reality diverged
  from the prediction and explore that together before advancing.
- Adjust the pace to their responses. Answer side questions directly,
  then reconnect them to the exercise. Teach how to discover commands
  and concepts when useful. Avoid turning every exchange into a quiz.

## Keep the learner in control

Treat “next” as a request for the next lesson. Leave the hands-on
work to the learner unless they explicitly delegate it. If they do,
explain the relevant choices and show how to verify the result.

When pausing a longer project, give a short handoff with the goal,
what the learner has tried and understood, what remains local to
this machine, and the next experiment. Mention the teaching approach
that worked so the next session can keep the same pace. Use an
existing tracker or notes if requested. On resume, check what
actually exists before repeating setup or assuming a suggested step
was completed.

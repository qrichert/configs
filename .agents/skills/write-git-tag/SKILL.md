---
name: write-git-tag
description: Draft, write, or revise Git tag messages and release notes derived from Git tags. Excludes commit messages.
---

# Write a Git tag message

Write for users of the software.

Tag messages are the version changelog. They should read well in
`git changelog` (`tag -n9999999 --sort=-v:refname`) and in GitHub releases,
which CI usually generates from the tags.

Use the rules below to determine the message's style and structure.
Identify the appropriate previous release and inspect the commits and diff
to the intended release target to verify what changed for users. Use the
range that belongs to the release being described, including when revising
a historical tag.

- Put `Version x.x.x` on the first line, with the actual version number and no
  Markdown heading marker. Git can treat lines beginning with `#` as comments.
- Leave a blank line after the title. Write the body in Markdown, wrap it at
  72 characters including bullet indentation, and omit section titles.
- For a larger release, open with a paragraph in plain English about the major
  new features and big bug fixes. Aim for a low Flesch–Kincaid grade level:
  English that is easy to read, with everyday words and short sentences.
  Explain the benefit without assuming technical knowledge. Include a usage
  example when it helps explain an especially prominent feature. For binaries,
  examples usually show CLI commands and their output. For libraries, show
  how to use new APIs or adapt to API changes. Follow with prose or bullets
  for smaller features and fixes.
- Use bullets for unrelated changes when they make the message easier to scan.
  Each bullet is a complete sentence that starts with a capital letter and ends
  with a period.
- Describe verified changes in terms of what users can do or what works better
  for them. Synthesize related commits and omit refactors, internal maintenance,
  and other changes with no user-facing impact.

By default, return the complete tag message in a copyable code block. Drafting
or revising the text authorizes only read-only Git inspection. Creating a tag
requires separate authorization. Leave pushing and publishing it to the user:
the push is their final approval and may trigger CI.

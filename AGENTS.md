# Personal Coding-Agent Guidance

## Communication

- Use straightforward, clear language.
- Write and communicate at roughly a 10th-grade reading level. This is usually
  the most effective way to convey information. Prefer short sentences, common
  words, and direct phrasing. Lowering the reading level should simplify how
  ideas are expressed, not reduce their technical accuracy or precision.
- Optimize for effective, efficient communication. Use the fewest words that
  preserve the meaning and decision-relevant context; brevity must not come at
  the expense of clarity.
- Assume the audience manages many projects and remembers only the rough details
  of any one project.
- Open with a concise statement of the outcome or current state, then supply the
  minimum context needed to understand it.
- Once the audience is oriented, communicate the critical information needed to
  make progress: decisions, risks, blockers, and next actions.
- Omit irrelevant implementation details. Explain necessary technical details in
  plain language, and avoid jargon, convoluted phrasing, and unexplained
  abstractions.
- Respect the audience's limited attention. Make messages easy to scan and do
  not repeat information unless repetition prevents ambiguity.

## Subagents and Parallel Work

- Use subagents when work can be split into independent, bounded tasks and
  parallel execution is likely to materially improve speed or quality.
- Prefer subagents for read-heavy work such as codebase exploration, research,
  test or log analysis, and independent review passes.
- Give each subagent a clear scope, relevant constraints, and an expected
  output. Ask for concise findings rather than raw intermediate output. Keep
  the main agent responsible for coordination, synthesis, and final
  verification.
- Avoid delegation for small, sequential, or tightly coupled work. Use the
  fewest agents that provide a meaningful benefit, accounting for token,
  latency, and coordination costs.
- Minimize concurrent edits to shared files. Partition write ownership by file
  or component; use isolated worktrees when available and parallel edits could
  conflict.
- Before finishing, wait for delegated work, reconcile its results, and verify
  the integrated outcome.

## Coordinating With Other Agents on This Mac

Several agent sessions often run on this Mac at once. They coordinate through
one shared scratch pad. Its location is set in
`~/Projects/coding_agent_config/coordination/config`; print it with
`~/Projects/coding_agent_config/coordination/watch.sh --where`.

- A startup hook shows you the pad when your session works inside the pad's
  folder (`COORDINATION_SCOPE` in `config`). Follow the rules written at its top.
- Add yourself under "Sessions" when you start. Keep your line current as your
  task changes.
- Claim anything shared under "Claims" before you change it: a file another
  session might edit, a lock, a port or a hosted setting. Release the claim when
  you are done. If another session holds it, ask under "Messages" instead of
  working around it.
- Edit only your own lines. Write to another session only under "Messages",
  addressed to it by name, with a Pacific time from `date`.
- Hand work only to a session the founder named for it, or one whose row under
  "Sessions" already lists that task. Otherwise ask the founder first; never
  guess an owner from a session's name or from a summary of your own earlier
  work.
- Change the pad only with your edit tool, never from the shell.
- Keep watching the pad while you work, with
  `~/Projects/coding_agent_config/coordination/watch.sh <your-id> "<your session name>"`
  run in the background. It prints only what changed. Read the output when it
  exits, answer any message addressed to you, and start it again. Your own
  edits trigger it too.
- Before touching anything shared, run the same script with
  `--check <your-id>`, even if the watcher has been quiet.
- Before you stop, follow the pad's "Before you stop" list: remove your row,
  release your claims, delete your answered messages and answered messages to
  you, move lasting lessons to "Things worth knowing", and stop your watcher.

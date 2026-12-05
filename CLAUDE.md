@AGENTS.md

## Claude Code

The project instructions are `AGENTS.md` (imported above), shared with
Codex. Edit them there; this file keeps only what is Claude Code's own.

- Hooks (`.claude/settings.json`): `.lua` edits are formatted and linted
  immediately; edits outside the repo are blocked; on stop, `make check`
  runs when the tree has changes. They replace the manual `make fmt`,
  `make lint` and `make check` steps in `AGENTS.md`'s workflow.
- Skills: `.claude/skills/` is the real folder (`.agents/skills` is a
  link to it for Codex); start one with `/<name>`. Where a skill offers
  `AskUserQuestion` or plain-text questions, use `AskUserQuestion`.

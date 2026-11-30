# Global rules

@flow.md

## Private context

- `~/.claude/work/` and `~/.claude/oss/` may hold gitignored notes and instructions for my work and open-source contexts. When a task touches one of those contexts, look for relevant files there and take them into account. They are absent on some machines; carry on without them.
- Each folder under `work/` and `oss/` may have a `README.md` that says what is there and when to read it. When that context is in play, read the index first and follow it.
- Never copy anything from `work/` or `oss/` into a repo, a commit, a PR or any other public place.

## Skills only I can start

Skills marked `disable-model-invocation: true` (`grill-with-docs`, `wayfinder`, `implement`, `retro` and others) are installed but missing from your skill list. When I name a skill you can't see, look under `~/.claude/plugins/cache/` and `~/.claude/skills/` for that name or a close one (`/merge` means `merged`) before calling it missing. If it's there, tell me to type `/<name>` at the start of a new message: a command inside pasted text or mid-sentence doesn't run. A hand-off prompt you write for a skill puts the command on the first line on its own, then the text for me to paste after it.

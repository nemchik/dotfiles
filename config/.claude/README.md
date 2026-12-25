# config/.claude

Portable Claude Code user config. Setup links this whole folder to `~/.claude`, so Claude Code's runtime files land here too. [`.gitignore`](.gitignore) is an allowlist that keeps them out of git. To track something new outside `hooks/`, add it there. Never `git add -f` anything here.

What the tree doesn't show:

- `settings.json`: Claude Code also writes here (plugins, `/config` changes), so expect diffs to review.
- `hooks/`: they give Claude Code's Bash and PowerShell tools each repo's Node. See [ADR 0002](../../docs/adr/0002-node-version-in-claude-code-tools.md).
- `work/`, `oss/`: private notes per context, each folder optionally indexed by its own `README.md`. Only the folders are tracked.

## Skills meant for claude.ai too

`personal-instructions` is also uploaded to claude.ai and shared through org marketplaces. Per the [Claude Code skills docs](https://code.claude.com/docs/en/skills) (not yet tested in a real upload), claude.ai rejects any frontmatter key beyond `name`, `description`, `license`, `compatibility`, `metadata` and `allowed-tools`, so the skill has no `disable-model-invocation`; its description names only itself, so it runs only when asked for by name.

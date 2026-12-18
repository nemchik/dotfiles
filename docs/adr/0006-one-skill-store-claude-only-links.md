# Skills live in .agents/skills, linked into .claude/skills by the skills CLI

A repo that carries its own skills commits them once, in `.agents/skills/`, managed by the `skills` CLI and pinned in `skills-lock.json`. Claude Code reads only `.claude/skills/` (checked on 2.1.346: a skill in `.agents/skills/` alone was not listed), so `skills install` links each skill into `.claude/skills/`, which is gitignored. A committed `skills.config.yaml` names `universal` (the `.agents/skills/` store) and `claude-code` as the only targets, in `agents.include` and `agents.default`; with `claude-code` alone, `skills add` copied a new skill into the gitignored `.claude/skills/` and nothing into `.agents/skills/`. Instructions stay in `AGENTS.md` with no `CLAUDE.md`, because Claude Code reads `AGENTS.md` only when no `CLAUDE.md` exists in the folder or above it.

A repo that carries a plugin's skill pack turns that plugin off in its `.claude/settings.json` (`enabledPlugins`, under every marketplace ID it comes from: `@claude-plugins-official`, `@mattpocock` and `@synced`), so only the Repo copy is listed. Deny rules did not do this: a denied Plugin copy stays listed, and Claude can pick it and fail.

## Considered Options

- **Copy mode into `.claude/skills/` only (`skills add -a claude-code --copy`)**: one tracked folder, but `skills install` still restores into `.agents/skills/` first, so a second copy comes back on every install, and the lock hash is defined over `.agents/skills/`.
- **Plugins only, nothing committed**: no per-repo pinning, and no pull request to review a skill change before agents follow it.
- **Our own link script (`link-claude-skills`)**: needed while `skills experimental_install` made no agent links. `skills install` makes the links itself (checked on 1.11.0), so the script was dropped.
- **`AI_AGENT=claude` in a wrapper and in CI**: added because an update on a CI runner, with no agent detected, wrote a second copy of every skill into another agent's folder (`agent/skills/`). The wrapper was dropped: in 1.11.0 an update of skills already in `.agents/skills/` writes only there. The skills workflow keeps it on its update step, because `skills update` ignores `skills.config.yaml` and sends a skill missing from `.agents/skills/` to every agent a CI runner detects. Each workflow's stray-file check stays as the guard.
- **Wrapper forcing `core.autocrlf=false`**: guarded the lock hash against a Windows clone with `autocrlf=true`. The shared Git config sets `input`, and CI's frozen install fails on a bad hash, so it was dropped.
- **Deny rules for each duplicated plugin skill**: see above. They also missed `pr` and every user-invoked skill.

## Consequences

- Turning a plugin off hides all of its skills in that repo, including any that the plugin's version has and the repo's copy lacks. That is intended: skill packs are installed whole, a newer pack may drop a skill on purpose, and the Repo copy wins. A repo or branch that doesn't carry a plugin's pack keeps that plugin on, and so does every folder without its own skills.
- A git worktree appears to get the main checkout's `.claude/skills/` links, so a stale worktree can show skills its own branch does not carry.

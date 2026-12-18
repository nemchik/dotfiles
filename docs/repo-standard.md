# Repo standard: AI tooling and line endings

How every repo I own sets up AI tooling and line endings. Start a new repo from [`templates/repo/`](../templates/repo/), and run [`scripts/scan-repos.sh`](../scripts/scan-repos.sh) to find repos that drift. Why it looks like this: [ADR 0006](adr/0006-one-skill-store-claude-only-links.md) (skills) and [ADR 0007](adr/0007-lf-in-repos-through-gitattributes.md) (line endings).

## Skills

A repo that carries skills commits each one once, in `.agents/skills/`, managed by the [`skills`](https://github.com/vercel-labs/skills) CLI (pinned in `devDependencies`, kept current by Renovate) and locked in `skills-lock.json`. Claude Code reads `.claude/skills/`, so `skills install` links each skill there: junctions on Windows, symlinks elsewhere. The links are local and gitignored.

- **`skills.config.yaml`** ([template](../templates/repo/skills.config.yaml)) is committed and names `universal` (the `.agents/skills/` store) and `claude-code`, and nothing else, in both `agents.include` and `agents.default`. `install` and `add` read it. Both are needed: with `claude-code` alone, `add` copies a new skill into the gitignored `.claude/skills/` and writes nothing to `.agents/skills/`.
- **npm scripts** ([template](../templates/repo/package-scripts.json)): `skills`, `skills:add`, `skills:check`, `skills:install`, `skills:list` and `skills:update`, each calling the `skills` binary directly. No wrapper script, no link script, no agent flags on `add`, and no `install` after `update` (the links point at the `.agents/skills/` folders, and `update` adds no new skills).
- **Update workflow**: runs `npm run skills:update` weekly and opens a pull request, with `AI_AGENT: claude` on the update step and nowhere else. `skills update` ignores `skills.config.yaml`, and a skill missing from `.agents/skills/` would go to every agent a CI runner detects. A step after it fails when anything outside `.agents/skills/` and `skills-lock.json` changed. Locally no variable is needed. See [the steps](#update-workflow-steps) below.
- **Repo docs**: each skills repo keeps a short `docs/agents/skills.md` with the commands, the plugin turn-off and the update workflow, so contributors without these dotfiles can follow it.

### Update workflow steps

After the repo's own checkout and install steps:

```yaml
# `skills update` ignores skills.config.yaml. A skill missing from `.agents/skills/` would go to
# every agent the runner detects (all of them); AI_AGENT=claude limits it to Claude Code.
-   run: npm run skills:update
    env:
        AI_AGENT: claude
-   name: Fail on files outside the skills
    run: |
        stray=$(git status --porcelain | grep -vE " (\.agents/skills/|skills-lock\.json)" || true)
        if [ -n "$stray" ]; then echo "$stray"; exit 1; fi
```

## Plugins that duplicate the skills

A repo that carries all of a plugin's skills turns that plugin off in its committed `.claude/settings.json` ([template](../templates/repo/.claude/settings.json)), under every marketplace ID it comes from: `@claude-plugins-official`, `@mattpocock` and `@synced`. Claude then lists only the **Repo copy**. An ID that isn't installed on a machine is ignored silently. Remove the entries for plugins the repo doesn't carry in full: turning a plugin off hides all of its skills, so a repo or branch that carries only some keeps it on.

No `Skill(...)` deny rules for plugin skills: a denied **Plugin copy** stays listed, and Claude can pick it and fail. Other permission rules stay.

## Instructions

`AGENTS.md` is the only instruction file. No `CLAUDE.md` in a repo or in a folder above it: Claude Code reads `AGENTS.md` only when there is none.

## Ignore lines

The root `.gitignore` ([template](../templates/repo/.gitignore)) has exactly these AI lines, and no other `.agents`, `.claude`, `.cursor` or similar entry:

- `.claude/worktrees/`, in every repo.
- `.claude/skills/`, only in a repo that carries skills.

`.claude/settings.json` stays committed.

## Line endings

`.gitattributes` ([template](../templates/repo/.gitattributes)) pins LF, with batch files as CRLF:

```gitattributes
* text=auto eol=lf
*.bat text eol=crlf
*.cmd text eol=crlf
```

When adding it to a repo with committed CRLF files, renormalize (`git add --renormalize .`) in a commit of its own. The shared Git config keeps `core.autocrlf = input` and the global attributes pin nothing, so forks and other people's repos are left to their maintainers.

## Starting or fixing a repo

1. Copy the files in `templates/repo/` you need. A repo without skills takes only `.gitattributes` and the `.claude/worktrees/` line of `.gitignore`.
2. For skills: `npm install --save-dev --save-exact skills`, merge `package-scripts.json` into `package.json`, then `npm run skills:add -- <owner/repo>` for each source. Add the update workflow after the repo's own checkout and install steps, and start one run by hand to check it.
3. Trim `.claude/settings.json` to the plugins the repo carries in full.
4. Delete any link script, wrapper, deny list or `CLAUDE.md`.
5. Run the scan.

## Scan

```bash
scripts/scan-repos.sh <owner>...   # default owner: nemchik
```

It checks every checkout under `~/git` (`SCAN_ROOT` overrides), linked worktrees included, whose `origin` belongs to one of the owners and that has no `upstream` remote, so forks and other people's repos are skipped. It reads only the files on disk, on the branch each checkout has out: no network, no Claude session. A workflow that lives only on another branch is not seen. It reports:

- a `skills.config.yaml` that doesn't name exactly `universal` and `claude-code`, or a repo with `.agents/skills/` and no config;
- missing or extra AI ignore lines;
- deny rules for plugin skills;
- any `CLAUDE.md` in or above the repo;
- link scripts, skills wrappers, and `skills*` npm scripts that don't call the CLI directly;
- `AI_AGENT` set anywhere but a skills workflow's update step, and an update step without it;
- a `.gitattributes` without `* text=auto eol=lf` or the CRLF lines for `*.bat` and `*.cmd`.

It exits 1 when any repo drifts. It does not check the plugin turn-off, which depends on what the repo carries, or anything that needs a clone, `npm ci` or Claude: those checks run by hand per repo.

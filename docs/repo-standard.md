# Repo standard: AI tooling and line endings

How every repo I own sets up AI tooling and line endings. Start a new repo from [`templates/repo/`](../templates/repo/). Why it looks like this: [ADR 0006](adr/0006-one-skill-store-claude-only-links.md) (skills) and [ADR 0007](adr/0007-lf-in-repos-through-gitattributes.md) (line endings).

## Skills

A repo that carries skills commits each one once, in `.agents/skills/`, managed by the [`skills`](https://github.com/vercel-labs/skills) CLI (pinned in `devDependencies`, kept current by Renovate) and locked in `skills-lock.json`. Claude Code reads `.claude/skills/`, so `skills install` links each skill there: junctions on Windows, symlinks elsewhere. The links are local and gitignored.

- **`skills.config.yaml`** ([template](../templates/repo/skills.config.yaml)) is committed and names `universal` (the `.agents/skills/` store) and `claude-code`, and nothing else, in both `agents.include` and `agents.default`. `install` and `add` read it. Both are needed: with `claude-code` alone, `add` copies a new skill into the gitignored `.claude/skills/` and writes nothing to `.agents/skills/`.
- **npm scripts** ([template](../templates/repo/package-scripts.json)): `skills`, `skills:add`, `skills:check`, `skills:install`, `skills:list` and `skills:update`, each calling the `skills` binary directly. No wrapper script, no link script, no agent flags on `add`, and no `install` after `update` (the links point at the `.agents/skills/` folders, and `update` adds no new skills).
- **Update workflow**: runs `npm run skills:update` weekly and opens a pull request, with `AI_AGENT: claude` on the update step and nowhere else. `skills update` ignores `skills.config.yaml`, and a skill missing from `.agents/skills/` would go to every agent a CI runner detects. A step after it fails when anything outside `.agents/skills/` and `skills-lock.json` changed. Locally no variable is needed. See [the steps](#update-workflow-steps) below.
- **Repo docs**: each skills repo keeps a short `docs/agents/skills.md` with the commands, the plugin turn-off and the update workflow, so contributors without these dotfiles can follow it.

### Update workflow steps

The update step and stray-file check from `suitescript-verify`'s tested [`sync-skills.yml`](https://github.com/nemchik/suitescript-verify/blob/main/.github/workflows/sync-skills.yml), which also has the schedule, permissions and the step that opens the pull request. They go after the repo's own checkout and install steps:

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

A repo that carries a plugin's skill pack turns that plugin off in its committed `.claude/settings.json` ([template](../templates/repo/.claude/settings.json)), under every marketplace ID it comes from: `@claude-plugins-official`, `@mattpocock` and `@synced`. Claude then lists only the **Repo copy**. An ID that isn't installed on a machine is ignored silently. The **Repo copy** always wins: skill packs are installed whole, and a newer pack may drop a skill on purpose, so a plugin stays off even when its version (an older org-synced copy, say) has a skill the repo's copy doesn't. Remove the entries only for plugins whose pack the repo doesn't carry at all; those stay on, as does every plugin in a folder without its own skills.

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
3. Trim `.claude/settings.json` to the plugins whose skill packs the repo carries.
4. Write a short `docs/agents/skills.md` with the commands, the plugin turn-off and the update workflow; `suitescript-verify`'s is an example.
5. Delete any link script, wrapper, deny list or `CLAUDE.md`.

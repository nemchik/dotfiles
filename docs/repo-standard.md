# Repo standard: AI tooling and line endings

The rules for AI tooling and line endings in every repo I own. The reasons are in [ADR 0006](adr/0006-one-skill-store-claude-only-links.md) (AI tooling) and [ADR 0007](adr/0007-lf-in-repos-through-gitattributes.md) (line endings), and the file contents in [`templates/repo/`](../templates/repo/).

## Skills

A repo that carries skills commits each one once, in `.agents/skills/`, managed by the [`skills`](https://github.com/vercel-labs/skills) CLI (pinned in `devDependencies`, kept current by Renovate) and locked in `skills-lock.json`. `skills install` links them into the gitignored `.claude/skills/`: junctions on Windows, symlinks elsewhere.

- **`skills.config.yaml`** ([template](../templates/repo/skills.config.yaml)) is committed and names only two targets, `universal` and `claude-code`. `install` and `add` read it.
- **npm scripts** ([template](../templates/repo/package-scripts.json)) call the `skills` binary directly. No wrapper script, no link script, no agent flags on `add`, and no `install` after `update` (the links point at the `.agents/skills/` folders, and `update` adds no new skills).
- **Update workflow**: runs `npm run skills:update` weekly and opens a pull request, with `AI_AGENT: claude` on the update step and nowhere else, then checks for stray files ([steps](#update-workflow-steps)).
- **Repo docs**: a short `docs/agents/skills.md` with the commands, the plugin turn-off and the update workflow, so contributors without these dotfiles can follow it.

### Update workflow steps

Copy [`sync-skills.yml`](https://github.com/nemchik/nemchik/blob/master/.github/workflows/sync-skills.yml) from `nemchik/nemchik`, changing `ref: master` (in both jobs) to the repo's default branch and the setup step to the repo's own. It has two jobs, so the token that can write to the repo never shares a runner with npm packages:

1. **`update`** has `contents: read` and `persist-credentials: false`. It installs, runs the update and the stray-file check below, and uploads the changes as a patch. With no changes, the second job is skipped.
2. **`pull-request`** has the write permissions and runs no npm. It treats the patch as untrusted: it applies it with `git apply --index`, fails unless every change is a regular file in `.agents/skills/` or `skills-lock.json`, then opens the pull request.

```yaml
# `skills update` ignores skills.config.yaml. A skill missing from `.agents/skills/` would go to
# every agent the runner detects (all of them); AI_AGENT=claude limits it to Claude Code.
-   run: npm run skills:update
    env:
        AI_AGENT: claude
-   name: Fail on files outside the skills
    run: |
        stray=$(git status --porcelain | grep -vE "^.. (\.agents/skills/|skills-lock\.json$)" || true)
        if [ -n "$stray" ]; then echo "$stray"; exit 1; fi
```

## Plugins that duplicate the skills

A repo that carries a plugin's skill pack turns that plugin off in its committed `.claude/settings.json` ([template](../templates/repo/.claude/settings.json)), under every marketplace ID it comes from. An ID that isn't installed on a machine is ignored silently. The **Repo copy** always wins, even when the plugin's version has a skill the repo's copy doesn't. Plugins whose pack the repo doesn't carry stay on.

No `Skill(...)` deny rules for plugin skills. Other permission rules stay.

## Instructions

`AGENTS.md` is the only instruction file. No `CLAUDE.md` in a repo or in a folder above it.

## Ignore lines

The root `.gitignore` has the [template](../templates/repo/.gitignore)'s AI lines that apply, and no other `.agents`, `.claude`, `.cursor` or similar entry.

## Line endings

`.gitattributes` is the [template](../templates/repo/.gitattributes)'s. When adding it to a repo with committed CRLF files, renormalize (`git add --renormalize .`) in a commit of its own.

## Starting or fixing a repo

1. Copy the files in `templates/repo/` you need. A repo without skills takes only `.gitattributes` and the `.claude/worktrees/` line of `.gitignore`.
2. For skills: `npm install --save-dev --save-exact skills`, merge `package-scripts.json` into `package.json`, then `npm run skills:add -- <owner/repo>` for each source. Add the update workflow and start one run by hand to check it.
3. Trim `.claude/settings.json` to the plugins whose skill packs the repo carries.
4. Write `docs/agents/skills.md`; `suitescript-verify`'s is an example.
5. Delete any link script, wrapper, deny list or `CLAUDE.md`.

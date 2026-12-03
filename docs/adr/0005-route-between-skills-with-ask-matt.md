# Route between skills with ask-matt

`config/.claude/flow.md` used to define the route through Matt Pocock's skills, and `/sync-flow` copied it into each repo as `docs/agents/workflow.md`. ask-matt, which ships with the skills, now covers the same ground: which skill comes next, and at each phase boundary whether to continue, `/clear`, `/handoff`, use a subagent or `/compact`. Keeping a second flow meant re-syncing it whenever the skills changed, and the two drifted. So `flow.md`, `/sync-flow` and the synced `workflow.md` files are gone, and routing comes from ask-matt.

ask-matt is user-invoked (`disable-model-invocation: true`), so the agent can't call it. `CLAUDE.md` has it read as files instead: its `SKILL.md` and `PHASE-BOUNDARIES.md`, before the first skill and whenever a skill finishes its job. Each `AGENTS.md` in a repo others contribute to says the same, so contributors who don't use these dotfiles get the routing too. ask-matt lags the skills, so a skill's own `SKILL.md` wins over it, and ask-matt or a skill wins over my own rules once it covers the same ground.

`CLAUDE.md`'s "My additions" keeps only what no skill covers.

## Considered Options

- **Keep `flow.md` and sync it:** full control, but every skills release meant re-checking and re-syncing every repo.
- **Make ask-matt model-invoked:** the agent could call it, but that means overriding the plugin's own setting on every update, and the agent would choose when to route instead of doing it at every boundary.

## Consequences

These `flow.md` rules were dropped on purpose. A review that finds them missing isn't finding a gap:

- The larger-work route for a grilling that records an ADR or changes how the agent's tools run. ask-matt routes on whether the build is multi-session.
- "`/to-spec` may be skipped". ask-matt decides when a spec is needed.
- "A step the flow calls for is never skipped silently." Reading the skill's `SKILL.md` before skipping a step replaces it.
- Approval words. `grilling` waits for confirmation.
- Model tiers and the fail-twice escalation. The model is picked per session.
- The `git status` / unpushed check before `/code-review`. `implement` commits first.
- `Closes #N` for a parent spec issue, and rewriting `implement-spec`'s PR body at ready and after review.
- "A fresh `/code-review` never fixes and spawns no extra reviewers". The skill only reports.

These `flow.md` rules are covered elsewhere now:

- "`/to-tickets` leaves the parent issue open". The skill doesn't close or change a parent issue.
- "The user starts every step". Most skills are user-invoked, so only the user can start them, and `CLAUDE.md`'s "Phase boundary" ends each step by naming the next one.

The other consequences:

- Where a PR's tickets close is a repo's own business. `/merged` reads it from the repo's docs, because some repos deliver work to long-lived branches other than the default one, and GitHub closes tickets only on the default branch. When the docs don't say, it asks.
- Review passes stop by rule (`CLAUDE.md`'s "Reviews"), not by agreement between reviewers.

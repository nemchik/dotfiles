# Global rules

@~/.claude/work/instructions.md

## Private context

- `~/.claude/work/` and `~/.claude/oss/` may hold gitignored notes and instructions for my work and open-source contexts. When a task touches one of those contexts, look for relevant files there and take them into account. They are absent on some machines; carry on without them.
- Each folder under `work/` and `oss/` may have a `README.md` that says what is there and when to read it. When that context is in play, read the index first and follow it.
- Never copy anything from `work/` or `oss/` into a repo, a commit, a PR or any other public place.

## Skills

`ask-matt` routes between the skills. It's user-invoked, so read it rather than call it: its `SKILL.md` and `PHASE-BOUNDARIES.md`, from the repo's `.agents/skills/ask-matt/` when present, else the newest `ask-matt/` under `~/.claude/plugins/cache/`.

- **Phase boundary.** Before the first skill and whenever a skill finishes its job, read ask-matt, then end with the next step and the boundary move its tree picks, with the reason.
- **ask-matt lags the skills.** Before stating what a skill does or skipping a step, read that skill's `SKILL.md`: it wins over ask-matt. A skill ask-matt doesn't name may be renamed (check the plugin's `CHANGELOG.md`) or come from elsewhere.
- **User-invoked skills** (`disable-model-invocation: true`) are installed but missing from your skill list. When I name one you can't see, look under `~/.claude/plugins/cache/` and `~/.claude/skills/` (`/merge` means `merged`), then tell me to type `/<name>` at the start of a new message. A hand-off prompt you write puts the command alone on its first line, then the text to paste after it.

## My additions

These cover what ask-matt and the skills don't. Once ask-matt or a skill covers the same ground, ask-matt or the skill wins.

- **Evidence comes from the real thing.** A claim about how a tool, shell or harness behaves (ADR, commit, PR Evidence) is checked where it runs: a new session, a hook the harness fires, CI. Label a stand-in check "simulated". A build whose main claim is only simulated runs the real check before review, or gives me numbered check steps with expected output and waits.
- **Reviews.** Every build gets the build skill's own review, then `/mattpocock-skills:code-review` in a fresh session. Each pass runs once and reports. Fresh findings go back to the building session if it's open, uncleared and under ~150k tokens; otherwise to a fresh `/implement` seeded with them. Recommend another fresh pass only after fixes that change behaviour or tests, or touch files the review didn't flag.
- **PR template outranks `pr`.** Keep its headings and order, fit `pr`'s sections into the matching ones, and append the rest. Where they conflict, or the template forbids extra sections, the template wins.
- **Builds** happen on a feature branch and finish by pushing and opening a PR.
- **`Closes #N`** goes in the PR body for each ticket the PR delivers.
- **After a PR merges**, the next step is `/merged`.
- **Outside a repo I own**, `GLOSSARY.md` and ADRs go under `~/.claude/work/<context>/` or `~/.claude/oss/<context>/` as `GLOSSARY.md` and `adr/`, never to that repo or its tracker.

---
name: merged
description: Post-merge cleanup. Verify the work is merged, delete merged local and remote branches, remove clean worktrees, and report what was removed and kept. Use for /merged after a PR merges.
disable-model-invocation: true
---

# Merged

Clean up after a merge. Act on your own for git housekeeping, local or remote, when you are highly confident; when you aren't, such as when the checks below don't settle whether a branch can or should be deleted, ask me. A branch that fails a check is kept and reported, not asked about. Confirm anything that posts or changes something outside git.

## Never touch

- These branches, local or remote: the default branch, a protected branch, one the repo's docs describe as long-lived, the head of another open PR, and the base of any open or merged PR.
- The remote copy of a branch whose PR someone else opened (its `author` isn't `gh api user --jq .login`).
- A branch with commits that are in no merged PR and not in the default branch (check with `git cherry <default> <branch>`; a `+` line is unique work).
- A dirty worktree (`git -C <path> status --porcelain` is not empty), and stashes.
- A worktree whose path is not reachable from this environment. From a VM, WSL or container, worktrees registered with Windows paths (`C:/...`) look prunable. Don't run `git worktree prune` and don't remove them; report them as kept.

Valuable unmerged work is kept until a PR for it is opened and accepted. Say which future PR it belongs to.

## Where the work landed

GitHub closes a PR's `Closes #N` tickets only when it merges into the default branch. Some repos deliver most work to other long-lived branches, such as one per environment or release, and keep the default branch for something else; a PR merged there is delivered work whose tickets stay open. So when the PR's base isn't the default branch, read the repo's `AGENTS.md` and the docs it points to for what that branch is and when its tickets close, and follow them. Branch names and protection don't settle it: a protected branch can be an integration branch, and repos close tickets at different points, such as on the first environment or only on production. When the docs don't say, ask me for each ticket.

## Steps

1. **Orient.** `git fetch --prune origin`. Find the default branch with `gh repo view --json defaultBranchRef`. The target branch is the argument, else the current branch.
2. **Verify the merge.** `gh pr list --state merged --head <branch> --json number,author,headRefOid,mergedAt,baseRefName`. The merge is verified only when a PR is merged and the local branch tip equals its `headRefOid` or is an ancestor of it. Squash merges hide this from `git branch --merged`, so use the PR, not the graph. If it isn't verified, stop and report. Then check the branch against **Never touch**: the repo's `AGENTS.md` and the docs it points to, `gh pr list --state open` with `--head <branch>` and again with `--base <branch>`, `gh pr list --state merged --base <branch>`, and `gh api 'repos/{owner}/{repo}/branches/<branch>' --jq .protected` (covers branch protection and rulesets; a 404 means no such branch there).
3. **Update the base branch.** Switch to the PR's `baseRefName` (or use the worktree that has it) and `git pull --ff-only`. If the switch would carry uncommitted changes, stop and report them.
4. **Remote branch.** Get its tip with `git ls-remote origin refs/heads/<branch>`; no output means it is already gone, so carry on. Delete it only when the tip equals the PR's `headRefOid` or is an ancestor of it: `git push --force-with-lease=<branch>:<tip> origin --delete <branch>`. The lease refuses the delete if someone pushed since; keep the branch then.
5. **Worktrees.** `git worktree list --porcelain`. From the main worktree, remove each clean, reachable worktree that is on the branch or has no branch left: `git worktree remove <path>`.
6. **Local branch.** `git branch -D <branch>` (`-D` because squash merges are not ancestors). Git refuses while a worktree you kept is on the branch; keep the branch too.
7. **Sweep.** Repeat steps 2 and 4 to 6 for every other local branch. Anything that fails a check is kept.
8. **Non-local follow-ups.** Linked issues still open, criteria not ticked, PR comments to answer: draft the change locally, show it, and act only after the user confirms. Never post without confirmation. When the PR's base isn't the default branch, decide its tickets by **Where the work landed**.

## Report

End with exactly three short sections:

- **Removed:** branches (local/remote) and worktrees.
- **Kept:** each with the reason (such as unmerged work, commits pushed after the merge, protected, someone else's PR, dirty, unreachable path).
- **Uncommitted changes:** per worktree, or "none".

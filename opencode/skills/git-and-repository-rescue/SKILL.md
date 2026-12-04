---
name: git-and-repository-rescue
description: Safely resolve Git branches, remotes, diffs, merge/rebase conflicts, commits, PR targets, detached HEAD, and accidental repository changes.
---

# Git and repository rescue

## Diagnose before acting
- Start with `git status --short --branch`, `git remote -v`, `git branch -vv`, and a concise graph such as `git log --oneline --graph --decorate -12` where relevant.
- Inspect `git diff` for unstaged changes and `git diff --cached` for staged changes. Explain the direction of comparison; `git diff A..B` and `git diff A B` may be interpreted differently depending on the command.
- Distinguish local branches from remote-tracking refs, HEAD from upstream, fetch from pull, and merge from rebase.
- Verify the target branch for PRs and CI conventions rather than assuming `main` or `master` is correct. Look at repository instructions and recent workflow evidence.

## Protect work and history
- Before conflict resolution, inspect each side and identify the intended result. Never choose “ours” or “theirs” globally without understanding the merge/rebase context.
- Do not discard uncommitted work. If the working tree is dirty, make a backup/stash/temporary branch only with a clear explanation and a check that it preserves the user's work.
- Avoid force pushes and history rewrites unless specifically requested and the consequences are understood. Prefer `--force-with-lease` when rewriting shared history is explicitly justified.
- For a detached HEAD, identify whether commits need to be preserved on a branch before switching.
- Do not resolve package-lock or generated-file conflicts by random deletion. Regenerate with the project’s intended package manager/version and verify the resulting diff.

## Finish with verification
Report the final branch, commit relationship, working-tree state, and the specific command/result that confirms the fix. If the remote state is not fetched or accessible, say so.

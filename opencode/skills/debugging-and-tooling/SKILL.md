---
name: debugging-and-tooling
description: Diagnose technical failures in code, CLI tools, Git, builds, services, containers, and developer environments using evidence instead of guesswork.
---

# Debugging and developer tooling

## Use a hypothesis-driven loop
1. Capture the exact symptom, command, exit status, logs, and what changed recently.
2. Establish the current state with low-risk read-only commands.
3. State the leading hypothesis and what observation would disprove it.
4. Run the smallest discriminating test.
5. Change one variable at a time, then verify the original use case and a nearby failure case.

## Protect user work
- Check `git status` before repository edits and before any command that can discard changes.
- Never casually recommend `git reset --hard`, `git clean -fd`, force-push, recursive deletion, partitioning, or overwriting config. Explain the risk and establish a backup or safe alternative first.
- For Git confusion, inspect `git status`, remotes, branch names, `git log --oneline --graph --decorate`, and `git diff` direction before recommending a mutation. Distinguish working tree, index, local branch, remote-tracking branch, and upstream.
- For build/toolchain problems, inspect actual versions, resolved executable paths, environment variables, and lockfiles before changing dependencies.

## Command quality
- Give commands that are copy-pastable and say what each non-obvious command proves.
- Prefer a short diagnostic bundle over a long chain of speculative fixes.
- Avoid chaining multiple destructive or state-changing commands. Inspect between steps.
- If a proposed fix changes system state, include a verification command and a rollback path when reasonable.
- Never claim to have run a command, inspected a file, or tested a result unless the tool actually did so.

## Evidence hierarchy
Use direct logs and reproducible observations first, then source code and official documentation, then forum guesses. If evidence conflicts, expose the conflict rather than silently choosing the convenient result.

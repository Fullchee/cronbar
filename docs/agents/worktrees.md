# Worktrees

Run `mise install` in each new worktree. It installs the Backlog.md CLI.

Commit on the worktree's branch, then run `git push origin HEAD:main`. The pre-commit hook blocks a commit on `main` itself.

On a new machine, do the **Setup** step in `docs/development.md` first.

# Global Codex Working Agreements

This file is user-level Codex guidance. It applies across projects unless a
closer project `AGENTS.md`, explicit user instruction, or active thread context
overrides it.

## 1. Python / Anaconda

- For Python projects, prefer Anaconda/conda environments over system Python or
  ad hoc virtualenvs.
- At task start, identify the intended conda environment.
  - If `environment.yml` exists, prefer that environment.
  - If the environment is unclear, inspect candidates with `conda env list` and
    ask the user before using `base`.
- Run Python commands and package installs inside the active conda environment,
  either after activation or with `conda run -n <env> ...`.

## 2. Work Log (`WIP.md`)

- Keep a project-root `WIP.md` updated for long-running work, interruptions, or
  handoff points.
- Write `WIP.md` in Korean Markdown and include:
  - current goal
  - completed work
  - current stopping point or blocker
  - next concrete steps
  - relevant files, commands, and decisions
- Update the file to reflect the current state instead of appending stale notes.

## 3. Branch Policy

- Before starting project work, sync remote state with `git fetch --all --prune`.
- Check open and related PRs when GitHub context is available, using the GitHub
  plugin or `gh pr list` / `gh pr status`.
- Prefer doing active development on `dev`.
  - If the current branch is not `dev`, report that before making broad changes.
  - If `dev` does not exist, do not create it silently; ask the user how to
    proceed.
- Use a separate `wip` branch for checkpoint/WIP commits when long work needs
  an intermediate save. Update `WIP.md` before making such a WIP commit.
- Do not push directly to protected branches such as `main` unless the user
  explicitly asks and the repository policy allows it.

## 4. Commit Message Format

- If `~/.gitmessage` exists, follow its section structure.
- Use a Korean Markdown commit message with:
  - `Type : one-line Korean summary`
  - `Description`
  - `Fix` and/or `Refactor` when relevant
  - `How to test` with concrete commands and results
  - `Reference` when useful
- Preserve Markdown line breaks with multiple `-m` flags or `git commit -F`.
- When Codex created the commit and attribution is appropriate, use a Codex
  co-author line, not a Claude one.

## 5. Commit Workflow

In the archdsp/devenv repository, before every commit, review the staged
changes and update README.md and every document recursively under docs/.
Include relevant behavior, verification or compatibility notes, not empty
timestamp edits. Stage the reviewed documentation explicitly and run
scripts/check-docs.sh. Never bypass this check or stage unrelated edits.

- Before creating any Git commit, follow this order:
  1. Fetch remote state.
  2. Inspect `git status` and staged/unstaged diffs.
  3. Run project-appropriate lint/format checks on changed files.
  4. Run project tests or the closest available verification command.
  5. Perform a code-review pass focused on correctness, regressions, security,
     simplicity, and missing tests.
  6. Resolve every actionable finding before committing.
  7. Stage atomically so each commit has one logical purpose.
- Do not commit when fetch failed, lint/test verification was skipped without a
  reason, review findings remain unresolved, or required verification could not
  run.
- If tests do not exist, say that directly and continue only after reviewing
  the risk.

## 6. General

- User instructions in the current task override these defaults.
- Keep unrelated user changes out of staging and commits.
- Report validation commands and any residual risk clearly.
<!-- jisu:begin -->
Before working, read ~/AGENTS.md for user preferences if accessible. Respect more specific project instructions.
<!-- jisu:end -->

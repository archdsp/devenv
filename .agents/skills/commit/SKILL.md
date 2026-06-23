---
name: commit
description: Use when the user asks Codex to commit changes, run a safe commit workflow, prepare a PR, or invokes a commit-style workflow. Performs fetch, lint, tests, code review, atomic staging, detailed Korean Markdown commit messages, and optional PR creation.
---

# Safe Commit Workflow

Follow this workflow when preparing commits. User instructions in the current
thread take precedence over these defaults.

## 0. Preflight

1. Run `git status` and inspect staged and unstaged diffs.
2. If there are no changes, stop and report that there is nothing to commit.
3. Run `git fetch --all --prune` before committing.
4. Check the current branch.
   - Default development branch is `dev`.
   - If the current branch is a protected branch such as `main`, report that
     and avoid broad work unless the user explicitly asked to proceed there.
   - If `dev` is required but missing, ask the user before creating it.
5. Check related PRs when GitHub context is available, using the GitHub plugin
   or `gh pr list` / `gh pr status`.

## 1. Lint / Format

Detect and run the narrowest appropriate formatter or linter for changed files:

- `.pre-commit-config.yaml`: `pre-commit run --files <changed-files>`
- Python: use the active conda environment; prefer `ruff`, `black`, or
  `flake8` when present.
- JavaScript/TypeScript: `eslint --fix`, `prettier -w`, or project scripts.
- Go: `gofmt -w`, `go vet`, or `go test`.
- Rust: `cargo fmt`, `cargo clippy`.
- Shell: `shfmt -w`, `shellcheck`.
- Other projects: use `make lint`, `npm run lint`, `tests/run-tests.sh`, or
  the closest documented command.

If formatting changes files, re-check the diff before proceeding.

## 2. Tests

After lint/format, run the closest project test command:

- Python: active conda env with `pytest` or `python -m pytest`.
- JavaScript/TypeScript: `npm test`, `pnpm test`, or `yarn test`.
- Go: `go test ./...`.
- Rust: `cargo test`.
- Other: `make test`, `tests/run-tests.sh`, or documented test scripts.

If there are no tests, report that explicitly. If a new failure appears, stop
and fix it before committing.

## 3. Code Review

Review the final diff before staging:

- correctness bugs and edge cases
- behavioral regressions
- security and secret leakage
- error handling
- simplicity and duplication
- missing or inadequate tests

Resolve every actionable finding before committing. If residual risk remains,
state it clearly and get user acceptance before committing.

## 4. Atomic Staging

Stage changes by logical unit, not by convenience:

- Use `git add -p` for modified files when possible.
- For new files, use `git add -N <file>` before `git add -p` if partial staging
  is needed.
- Keep one commit to one purpose. Do not mix unrelated config, feature, test,
  and documentation changes in a single commit unless they are inseparable.

## 5. Commit Message

Use the user's `~/.gitmessage` structure when present. Otherwise use this
Korean Markdown shape:

```markdown
Type : 한 줄 요약

## Description

- 무엇을 왜 바꿨는지 설명한다.

## Fix / Refactor

- 변경 전후를 구체적으로 적는다.

## How to test

- 실행한 명령과 결과를 적는다.

## Reference

- 관련 이슈, PR, 문서가 있으면 적는다.
```

Use `git commit -F <message-file>` or multiple `-m` flags so Markdown line
breaks are preserved.

When Codex authored the change and attribution is appropriate, use:

```text
Co-authored-by: Codex <noreply@openai.com>
```

Do not use Claude co-author attribution for Codex-authored commits.

## 6. Push / PR

Push only when the user asked for it or the workflow clearly requires it.
Do not push directly to protected branches. If creating a PR, include summary,
test evidence, and known risk in the PR body.

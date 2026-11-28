---
name: batch-run
description: Run predictable multi-step shell work (install, build, test, scaffolding, file moves) as one batch instead of one command per turn; only the final output, or the first failure, enters context. Use when the next steps don't depend on reading earlier output. Not for exploration/debugging or irreversible commands.
---

# batch-run

Goal: fewer turns and fewer tokens. When the steps can be predicted in advance, send them together. Read only the final result. If a step fails, switch to normal mode.

## When to use it
Use it when **the next step does not depend on what the previous step printed**:
- Dependency install → build → test
- Project scaffolding, creating folders and files, copying and moving
- Format, lint, type check chains
- Repetitive tasks with known commands (environment setup, generate commands)

## When NOT to use it

### 1. Irreversible commands: never in a batch
These run as **separate, single** commands. Check the result first, and get confirmation if needed:
- `rm -rf`, `git clean -fd`, `git reset --hard`, overwriting files with `>` redirection
- `git push` (especially `--force`), publishing tags or releases, `npm publish`
- DB migrations, `DROP` and `TRUNCATE`, writing to production data
- Deploys, writes to remote services, sending email or messages, payments
- System-level changes such as `sudo`, package removal, or `systemctl`

Why: in a batch, a step that silently produced a wrong result (exit 0 with bad content) feeds into the next step. With a reversible step that costs a rerun. With an irreversible one it causes damage. The rule: **put all safe steps in the batch, and run the irreversible step on its own after the batch result has been checked.**

### 2. Exploration and investigation: not recommended
- "Find the error", "where is this function used", "why is it slow" types of work
- Any case where the next command will be chosen **based on the output**
- Unfamiliar repo, unknown file structure, unclear error

Why: a batch only works when the predictions are correct. In exploration the predictions are unreliable, so the batch either runs unnecessary commands or goes in the wrong direction. Step by step is cheaper here.

## How to use it
```bash
~/.claude/skills/batch-run/batch-run.sh \
  'npm ci' \
  'npm run build' \
  'check: test -f dist/index.js' \
  'npm test -- --silent'
```
- Every step runs in its own `bash -c`. Steps are independent, so a `cd` does not carry over to the next step. Write it inside the step instead: `'cd app && make'`.
- It stops at the first error and prints the failing step plus its last 40 lines.
- On success it prints only the last 15 lines of the last step.
- Full logs: `~/.cache/batch-run/<time>/stepN.log`. Read them only when needed.
- Change the line counts with `BATCH_TAIL_OK` and `BATCH_TAIL_FAIL`.

## Checkpoints (required)
Exit code 0 does not mean "correct". After critical steps, add a `check:` step that tests the expected result:
- `check: test -f build/app`
- `check: grep -q '"version": "2.1.0"' package.json`
- `check: ! grep -rq TODO_REPLACE src/`

## On failure
1. Read the error output that was printed. If it is not enough, open the relevant `stepN.log`.
2. Fix the problem (normal mode, step by step).
3. Send **only the remaining steps** as a new batch. Do not rerun steps that already succeeded.

## Simple cases
For 2–3 short commands, `cmd1 && cmd2 && cmd3` is enough. Use the script when output is long (install, build) or a checkpoint is needed.

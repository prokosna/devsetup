---
name: agy-coworker
description: Use a second model via the `agy` CLI (Gemini 4 Neon) as a coworker to raise confidence in task quality — third-party review of a finished change, a second opinion on a plan or design, or delegating well-specified implementation. Use after finishing an implementation and self-review (before reporting done, committing, or opening a PR), before committing to a non-trivial design, or when the user mentions agy, Gemini, Neon, a third-party review, or a second opinion.
---

# agy coworker

A different model catches blind spots you share with your own self-review. The coworker reads or implements; **you stay accountable** — verify everything it says or writes before relying on it.

All scripts live in `~/.claude/skills/agy-coworker/scripts/`, must be run from inside the target git repo, and can take minutes: use a long Bash timeout (600000 ms) or run in background. Inputs (context, prompt, work order) go in the session scratchpad or `/tmp`, never in the repo.

A non-zero exit means the run did **not** complete (timeout, cut-off, quota, empty output, forbidden edits/commits). agy itself exits 0 in these cases; the scripts detect them from the log. Never treat a failed run as a result — fix the cause and rerun. If the model is unavailable (quota), tell the user instead of silently switching.

## Checking quota

Never probe quota by running a real request (a test prompt, a dispatch or a review): when the quota is exhausted that only wastes time. Ask agy for its usage instead:

```sh
agy --print "/usage"
```

It prints one row per model family and window, tab-separated: family, window, remaining, reset time (UTC), e.g.

```
Gemini Models	Weekly Limit Remaining	20%	2026-12-13T07:38:14Z
Gemini Models	Five Hour Limit Remaining	100%	2026-12-07T08:38:14Z
```

The `Gemini Models` rows cover neon, helium and hydrogen. If either window shows `0%`, agy is unavailable until that reset time; plan around it (or use the fallback the user has set) instead of trying. Check `/usage` before a batch of dispatches or reviews and whenever resuming after a pause. If a run still fails with `RESOURCE_EXHAUSTED` / "Individual quota reached" although `/usage` showed remaining quota, trust the failure, note the reset time from the error, and do not retry before it.

## Models

| Use | Default | Heavier / lighter |
|---|---|---|
| Review, consult | `gemini-4-neon-medium` | `gemini-4-neon-high` for large, risky, security- or concurrency-heavy work |
| Implementation | `gemini-helium-medium` | `gemini-helium-high` for work medium gets wrong. Helium succeeds Hydrogen (same price, stronger, fewer tokens); `gemini-4-hydrogen-*` remains as a fallback |
| Cheap lookups | `gemini-4-neon-low` | |

Override with `-m <model>`. `agy models` lists what's available.

## 1. Review a finished change (default completion step)

After implementation and your own self-review (checks pass, full diff re-read). Skip only for trivial changes (typos, comments, docs-only, config value tweaks) or when the user says so.

1. Write a context file: purpose, requirements / acceptance criteria, deliberate design decisions, and what to scrutinise. Without intent the reviewer produces noise.
2. `scripts/review.sh -c <context-file> [-b <base-ref>] [-m <model>]`
   Reviews committed + uncommitted + untracked changes against the merge-base with the default branch. Read-only.
3. Triage every finding — the reviewer is a peer, not an authority. Verify it against the code; *accept* (real), *reject* (wrong, out of scope, or conflicts with project rules / user instructions), or *ask* (needs a user decision). Fix accepted ones and rerun checks.
4. After non-trivial fixes, rerun with the context file plus a note of what changed. Stop when no accepted blocker/major findings remain, or after 3 rounds.
5. Report to the user: rounds run, findings fixed, findings rejected with a one-line reason, open decisions.

## 2. Consult on a plan, design, or question

Before committing to a non-trivial design, or when you are unsure about an approach or an unfamiliar area of the codebase.

1. Write a prompt file: the problem, constraints, your proposed approach and alternatives considered, and the specific questions. Ask it to find weaknesses, not to agree.
2. `scripts/consult.sh [-m <model>] <prompt-file>` — read-only.
3. Weigh its points against your own reasoning; adopt what holds up and say what changed in your plan.

## 3. Delegate implementation

Only when the user asks to use agy as the implementer, or a project's CLAUDE.md/AGENTS.md sets that up (then follow the project's own dispatch process instead of this one). You act as supervisor.

1. Write a Work Order — self-contained, since the Implementer has none of your context:
   - Goal and acceptance criteria.
   - Exact files/modules to touch and those not to touch; relevant project rules and docs to read first.
   - Interfaces/signatures to keep or create; examples of existing code to follow.
   - Gates to run (tests, lint, type check) and the exact commands.
   - "Do not commit" (the script enforces it too), and the report format you want back.
   Keep each order small enough to verify in one sitting.
2. `scripts/dispatch.sh [-m <model>] <work-order-file>`. Set `AGY_TIMEOUT` above the time the gates need (default 30m).
3. Supervise: read the full diff yourself, run every gate yourself (don't trust its report), and fix or send a follow-up Work Order for gaps. A run that exits non-zero with a changed tree still needs review — never discard or keep the changes blindly.
4. Then run **1. Review** on the result as with any other change; you commit only after that.

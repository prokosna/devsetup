@~/.config/agents/AGENTS.md

# Claude Code

## Second-model coworker (`agy-coworker` skill)

Use another model via `agy` to gain confidence in your work rather than relying on your own judgment alone:

- **Every implementation task ends with:** self-review (project checks pass, full diff re-read) → third-party review with `agy-coworker` → verify findings, fix the valid ones, re-review after non-trivial fixes (max 3 rounds) → report what was found, fixed, and rejected and why. Do this before reporting done, committing, or opening a PR. Skip the review only for trivial changes (typos, comments, docs-only, config value tweaks) or when the user says so.
- **Before committing to a non-trivial design** or when unsure of an approach, consult it for a second opinion.
- **Delegate implementation** to it only when the user or the project asks for that.

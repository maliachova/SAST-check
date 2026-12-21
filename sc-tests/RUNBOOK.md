# System Checks – per commit (C1–C18) runbook

Helper: `sc-tests/sc.sh` (Git Bash, repo root). It only commits locally; add `PUSH=1` to push.
Branches: production = `main`, staging = `develop` (script defaults; override with `PROD_BRANCH` / `STAGING_BRANCH`).

- `break [N]`  adds `src/sc-probe.js` (N blocks ≈ 3N violations: eval, md5, hardcoded password)
- `fix`        removes it again
- `noop`       neutral commit (no code change → violation count unchanged)
- `multi`      adds a Python file → a second language/analysis
- `special`    hostile commit message (C18) + violations
- `branch <b>` create/switch branch, `state` show probe state

**Calibrating the check.** Your current gate is `Total Violations < 2` (and study-K2 has 49), so it
is always failing. Per case, tune the threshold in the UI so the probe is the thing that flips it:
baseline of the production branch = **B** violations; set threshold to `< B+5`; `break 10` adds ≈30
→ fails; `fix` returns to B → passes. For "everything passes" cases (C4) use a threshold above B.
For characteristic checks (C1) add e.g. `Maintainability ≥ B` so "C (0.55)" formatting is visible.

Legend: **[repo]** done by commits here · **[UI]** done in project settings, no commit needed.

| # | Setup [UI] | Steps [repo] | Verify |
|---|---|---|---|
| C1 | perCommit, always; project-level check threshold just above baseline (include one characteristic condition + one numeric) | `branch $PROD; break 10` + push | 1 card: project, repo, branch, commit, each failed condition w/ label, rule, threshold, actual; "C (0.55)" style; link to project |
| C2 | as C1 | `branch $STAGING; break 10` + push | message sent |
| C3 | as C1 | `branch feature/x; break 10` + push | no message |
| C4 | as C1 but threshold above baseline+probe (or probe absent) | `branch $PROD; noop` + push | no message |
| C5 | always; check failing | `break` (C1), then `noop` + push | 2nd message sent; failure NOT marked new |
| C6 | addedIssues | start passing: `fix` (or baseline), push; then `break 10`, push | sent; failure marked isNew |
| C7 | addedIssues | after C6 (still failing): `noop`, push | no message |
| C8 | addedIssues | after C7: `fix`, push | no message |
| C9 | addedIssues | `break 10` (msg) → `fix` (none) → `break 10` | message only on the 3rd commit |
| C10 | always; check scoped to **one repo** that fails while project total passes | `break 10` on that repo | no message (only project-level reported) |
| C11 | always; project with 2 repos, each with its own check; repo B's check failing | commit to repo A (`noop`/`break`) – this repo is A | message includes B's stored failure, not new |
| C12 | set the failing check `isActive:false` | `break 10` + push | not evaluated, absent from message |
| C13 | daily | `break 10` + push | no per-commit message (daily digest only) |
| C14 | both | `break 10` + push | per-commit message now; also in next daily message |
| C15 | always, then repeat with addedIssues; repo analysed in 2 languages | `multi` (and `break`) + push | always: possibly 2 identical messages ⚠️; addedIssues: exactly 1 |
| C16 | edit a perCommit check threshold so it fails now | **no commit** | stored result updates in UI; no message |
| C17 | project is in teams of 2 organizations | `break 10` + push | possibly only one org notified ⚠️ (last org wins in the map) |
| C18 | repeat C1 on every platform (Slack, Teams, Google Chat, …) | `branch $PROD; special` + push | cards readable: check `<b>`, `<script>`, `**md**`, quotes, line breaks, emoji, backticks, link |

## Suggested execution order (minimises setup changes)
1. **always**: C4 → C1 → C2 → C3 → C5 → C12 → C18 → C15(always) → C10/C11 (needs repo-scoped checks / 2nd repo)
2. **addedIssues**: C6 → C7 → C8 → C9 → C15(addedIssues)
3. **frequency**: C13 → C14
4. **no-commit / org**: C16, C17

Reset between groups: `sc-tests/sc.sh fix` on the branch under test (if the probe is present).
Record each result (message received? count? isNew? formatting) next to the row above.

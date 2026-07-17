# Adaptive Agent Router

Adaptive Agent Router is a thin workflow-selection layer for capable coding
agents. It keeps upstream Superpowers and Matt Pocock skills unchanged, then
chooses the smallest process justified by the task.

## Why

Strict workflows help with architecture, migrations, security, and ambiguous
product work. Applying the same workflow to a typo or small local fix adds
questions, specs, plans, worktrees, and reviews without improving the result.

In a five-run GPT-5.6 Sol control, every simple typo fix invoked
`using-superpowers` plus one to three additional process skills. With this
overlay, all five runs made the same correct edit while invoking only
`adaptive-development-router`.

## Routing

| Task | Default route |
| --- | --- |
| Clear, reversible local change | Direct edit and targeted verification |
| Unknown-root-cause bug | Systematic debugging |
| Small approved plan | Direct execution |
| Large approved plan | Managed plan execution |
| Blocking product decision | Ask only that decision |
| Architecture, migration, security, or production risk | Full Superpowers workflow |
| Explicit `/grill-me` | Grill Me interview |

Explicit user and repository instructions always win. Destructive-operation
confirmation and fresh verification evidence are never reduced.

## Prerequisites

- GitHub Copilot CLI
- Superpowers plugin 6.1.0 or later
- PowerShell 7

## Install

```powershell
git clone https://github.com/MoriWang97/adaptive-agent-router.git
Set-Location .\adaptive-agent-router
pwsh -NoProfile -File .\scripts\install.ps1
pwsh -NoProfile -File .\scripts\check.ps1
```

The installer adds the router plus pinned `grill-me` and `grilling` skills. It
installs a separate user instruction file under `.copilot\instructions`.
Changed skills or instructions are not overwritten without explicit
`-ForceSkills` or `-ForceInstructions`.

Restart Copilot CLI after installation.

## Evaluate

The evaluator uses isolated temporary workspaces and inspects actual Copilot
JSONL `skill` calls:

```powershell
pwsh -NoProfile -File .\scripts\run-evals.ps1 -Model auto
```

Run one scenario:

```powershell
pwsh -NoProfile -File .\scripts\run-evals.ps1 `
  -Scenario low-risk-edit `
  -Model auto
```

Live model evaluations are intentionally not run on every pull request.
Deterministic PowerShell checks run in CI.

## Update dependencies

Update pinned revisions in `dependencies.json`, rerun `install.ps1`, then run
the full routing matrix. If an upstream change violates routing expectations,
adjust this overlay or defer the update; do not patch upstream.

## License

MIT

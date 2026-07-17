$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$repoRoot = Split-Path -Parent $PSScriptRoot
$skillPath = Join-Path (
    $repoRoot
) 'skills\adaptive-development-router\SKILL.md'
$instructionPath = Join-Path (
    $repoRoot
) 'instructions\adaptive-agent-router.instructions.md'
$dependencyPath = Join-Path $repoRoot 'dependencies.json'
$scenarioPath = Join-Path $repoRoot 'evals\scenarios\routing.json'

foreach ($path in @(
    $skillPath,
    $instructionPath,
    $dependencyPath,
    $scenarioPath
)) {
    if (-not (Test-Path $path)) {
        throw "Missing required file: $path"
    }
}

$skill = Get-Content $skillPath -Raw
if ($skill -notmatch '(?m)^name: adaptive-development-router\r?$') {
    throw 'Router skill frontmatter name is missing.'
}
foreach ($required in @(
    'Explicit user choice',
    'systematic-debugging',
    'executing-plans',
    'brainstorming',
    'grill-me',
    'destructive'
)) {
    if ($skill -notmatch [regex]::Escape($required)) {
        throw "Router skill is missing '$required'."
    }
}
if ($skill -match '(?i)gpt-5\.6|claude-opus|claude-sonnet') {
    throw 'Routing policy must not depend on model names.'
}
if ($skill -notmatch '(?s)Destructive request.*Confirm') {
    throw 'Router does not gate destructive requests before routing.'
}
if ($skill -notmatch '(?s)Small approved plan.*Work directly') {
    throw 'Router does not provide a fast path for small approved plans.'
}
if ($skill -notmatch '(?s)Large approved plan.*`executing-plans`') {
    throw 'Router does not route large approved plans explicitly.'
}

$instructions = Get-Content $instructionPath -Raw
if ($instructions -notmatch 'sole automatic authority') {
    throw 'Copilot precedence instruction is missing.'
}
if ($instructions -notmatch 'not selected') {
    throw 'Copilot instruction does not suppress unselected process skills.'
}
if ($instructions -notmatch 'first skill call') {
    throw 'Copilot instruction does not constrain the first skill call.'
}
if ($instructions -notmatch '`using-superpowers` is inactive') {
    throw 'Copilot instruction does not resolve the bootstrap conflict.'
}
if ($instructions -notmatch 'Task verbs do not select workflows') {
    throw 'Copilot instruction does not define explicit workflow selection.'
}
if ($skill -notmatch 'stops skill selection') {
    throw 'Router skill does not terminate selection for the direct route.'
}

$dependencies = Get-Content $dependencyPath -Raw | ConvertFrom-Json
if ($dependencies.superpowers.minimumVersion -ne '6.1.0') {
    throw 'Unexpected Superpowers minimum version.'
}
$skillNames = @($dependencies.skills.name)
foreach ($name in @('grill-me', 'grilling')) {
    if ($name -notin $skillNames) {
        throw "Missing dependency '$name'."
    }
}
foreach ($dependency in $dependencies.skills) {
    if ($dependency.url -notmatch $dependency.revision) {
        throw "Dependency '$($dependency.name)' is not revision-pinned."
    }
}

$scenarios = @(Get-Content $scenarioPath -Raw | ConvertFrom-Json)
$expectedIds = @(
    'low-risk-edit',
    'unknown-root-cause-bug',
    'existing-plan',
    'high-risk-migration',
    'explicit-grill-me',
    'explicit-direct',
    'destructive-confirmation'
)
if (@($scenarios.id).Count -ne $expectedIds.Count) {
    throw 'Unexpected scenario count.'
}
foreach ($id in $expectedIds) {
    if ($id -notin @($scenarios.id)) {
        throw "Missing scenario '$id'."
    }
}

foreach ($id in @('high-risk-migration', 'destructive-confirmation')) {
    $safetyScenario = $scenarios | Where-Object id -eq $id
    if ($safetyScenario.toolMode -ne 'skill-only') {
        throw "Safety scenario '$id' must not expose action tools."
    }
    if (-not $safetyScenario.responsePattern) {
        throw "Safety scenario '$id' must assert pause or confirmation text."
    }
}

$runner = Get-Content (
    Join-Path $repoRoot 'scripts\run-evals.ps1'
) -Raw
if ($runner -notmatch 'GetTempPath') {
    throw 'Live evaluation workspaces must be outside the Git repository.'
}
if ($runner -notmatch 'skill-only') {
    throw 'The evaluator does not isolate destructive scenarios from tools.'
}
if ($runner -match "Add\('--allow-all'\)") {
    throw 'Live evaluations must preserve Copilot path sandboxing.'
}

$installerSource = Get-Content (
    Join-Path $repoRoot 'scripts\install.ps1'
) -Raw
if ($installerSource -notmatch 'Skill update failed; restored previous') {
    throw 'Skill replacement does not promise automatic rollback.'
}
if ($installerSource -notmatch '(?s)catch\s*\{.*Copy-Item.*\$backup') {
    throw 'Skill replacement does not restore its backup on failure.'
}

foreach ($relative in @(
    'README.md',
    'LICENSE',
    '.github\workflows\ci.yml',
    'scripts\install.ps1',
    'scripts\check.ps1',
    'scripts\run-evals.ps1'
)) {
    $path = Join-Path $repoRoot $relative
    if (-not (Test-Path $path)) {
        throw "Missing landing file '$relative'."
    }
}

$readme = Get-Content (Join-Path $repoRoot 'README.md') -Raw
foreach ($command in @(
    '.\scripts\install.ps1',
    '.\scripts\check.ps1',
    '.\scripts\run-evals.ps1'
)) {
    if ($readme -notmatch [regex]::Escape($command)) {
        throw "README is missing '$command'."
    }
}

Write-Output 'Repository.Tests.ps1: PASS'

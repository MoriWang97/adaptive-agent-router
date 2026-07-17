[CmdletBinding()]
param(
    [string] $InstructionDestination = (
        Join-Path (
            $HOME
        ) '.copilot\instructions\adaptive-agent-router.instructions.md'
    )
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$repoRoot = Split-Path -Parent $PSScriptRoot
$dependencies = Get-Content (
    Join-Path $repoRoot 'dependencies.json'
) -Raw | ConvertFrom-Json
$errors = [Collections.Generic.List[string]]::new()

if (-not (Get-Command copilot -ErrorAction SilentlyContinue)) {
    $errors.Add('GitHub Copilot CLI is not installed.')
}
else {
    $plugins = (& copilot plugin list 2>&1 | Out-String)
    $pluginMatch = [regex]::Match(
        $plugins,
        'superpowers[^\r\n]*\(v(?<version>\d+(?:\.\d+){1,3})\)'
    )
    if (-not $pluginMatch.Success) {
        $errors.Add('Superpowers plugin is not installed.')
    }
    elseif (
        [version] $pluginMatch.Groups['version'].Value -lt
        [version] $dependencies.superpowers.minimumVersion
    ) {
        $errors.Add('Superpowers plugin is below the minimum version.')
    }

    $skills = @(& copilot skill list --json | ConvertFrom-Json)
    foreach ($name in @(
        'adaptive-development-router',
        'grill-me',
        'grilling'
    )) {
        if ($name -notin @($skills.name)) {
            $errors.Add("Skill '$name' is not installed.")
        }
    }
}

$source = Join-Path (
    $repoRoot
) 'instructions\adaptive-agent-router.instructions.md'
if (-not (Test-Path $InstructionDestination)) {
    $errors.Add("Instruction file is not installed: $InstructionDestination")
}
elseif (
    (Get-FileHash $source).Hash -ne
    (Get-FileHash $InstructionDestination).Hash
) {
    $errors.Add('Installed instruction file differs from this repository.')
}

if ($errors.Count) {
    $errors | ForEach-Object {
        Write-Error $_ -ErrorAction Continue
    }
    exit 1
}

Write-Output 'Adaptive Agent Router installation: PASS'

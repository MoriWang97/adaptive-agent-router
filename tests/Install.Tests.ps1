$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$repoRoot = Split-Path -Parent $PSScriptRoot
$installer = Join-Path $repoRoot 'scripts\install.ps1'
$tempRoot = Join-Path ([IO.Path]::GetTempPath()) "router-install-$PID"
$destination = Join-Path (
    $tempRoot
) 'adaptive-agent-router.instructions.md'
New-Item -ItemType Directory -Force -Path $tempRoot | Out-Null

try {
    'user-owned content' | Set-Content $destination

    $blocked = $false
    try {
        & $installer `
            -SkipSkillInstall `
            -InstructionDestination $destination
    }
    catch {
        $blocked = $true
    }
    if (-not $blocked) {
        throw 'Installer overwrote changed instructions without consent.'
    }

    & $installer `
        -SkipSkillInstall `
        -ForceInstructions `
        -InstructionDestination $destination
    $expected = Get-Content (
        Join-Path (
            $repoRoot
        ) 'instructions\adaptive-agent-router.instructions.md'
    ) -Raw
    $actual = Get-Content $destination -Raw
    if ($actual -ne $expected) {
        throw 'Forced installation copied unexpected instructions.'
    }

    $backupsBefore = @(
        Get-ChildItem "$destination.backup-*" -ErrorAction SilentlyContinue
    ).Count
    & $installer `
        -SkipSkillInstall `
        -InstructionDestination $destination
    $backupsAfter = @(
        Get-ChildItem "$destination.backup-*" -ErrorAction SilentlyContinue
    ).Count
    if ($backupsAfter -ne $backupsBefore) {
        throw 'Idempotent installation created an unnecessary backup.'
    }

    Write-Output 'Install.Tests.ps1: PASS'
}
finally {
    Remove-Item $tempRoot -Recurse -Force -ErrorAction SilentlyContinue
}

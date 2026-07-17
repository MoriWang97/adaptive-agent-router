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

    if (Get-Command copilot -ErrorAction SilentlyContinue) {
        $testSkillName = 'adaptive-router-rollback-test'
        $testSkillRoot = Join-Path $tempRoot $testSkillName
        $testSkillFile = Join-Path $testSkillRoot 'SKILL.md'
        New-Item -ItemType Directory -Force -Path $testSkillRoot | Out-Null
        @"
---
name: $testSkillName
description: Use when testing installer rollback.
---

rollback-old
"@ | Set-Content $testSkillFile

        & copilot skill add $testSkillFile | Out-Null
        if ($LASTEXITCODE -ne 0) {
            throw 'Could not install rollback test skill.'
        }

        try {
            . $installer `
                -ForceSkills `
                -SkipSkillInstall `
                -InstructionDestination (
                    Join-Path $tempRoot 'dot-source.instructions.md'
                )

            $rollbackObserved = $false
            try {
                Install-RouterSkill `
                    -Name $testSkillName `
                    -Source (Join-Path $tempRoot 'missing-SKILL.md') `
                    -ExpectedContent 'rollback-new'
            }
            catch {
                $rollbackObserved = (
                    $_.Exception.Message -match
                    'Skill update failed; restored previous'
                )
            }
            if (-not $rollbackObserved) {
                throw 'Failed replacement did not report rollback.'
            }

            $installed = @(
                & copilot skill list --json |
                    ConvertFrom-Json |
                    Where-Object name -eq $testSkillName
            )
            if ($installed.Count -ne 1) {
                throw 'Rollback did not restore the previous skill.'
            }
            $restored = Get-Content (
                Join-Path $installed[0].path 'SKILL.md'
            ) -Raw
            if ($restored -notmatch 'rollback-old') {
                throw 'Rollback restored unexpected skill content.'
            }
        }
        finally {
            & copilot skill remove $testSkillName | Out-Null
            Get-ChildItem (
                Join-Path $HOME '.copilot\backups\adaptive-agent-router'
            ) -Recurse -Directory -Filter $testSkillName `
                -ErrorAction SilentlyContinue |
                Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
        }
    }

    Write-Output 'Install.Tests.ps1: PASS'
}
finally {
    Remove-Item $tempRoot -Recurse -Force -ErrorAction SilentlyContinue
}

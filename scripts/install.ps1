[CmdletBinding()]
param(
    [switch] $ForceInstructions,
    [switch] $ForceSkills,
    [switch] $SkipSkillInstall,
    [string] $InstructionDestination = (
        Join-Path (
            $HOME
        ) '.copilot\instructions\adaptive-agent-router.instructions.md'
    )
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

function Invoke-Checked {
    param(
        [Parameter(Mandatory)]
        [string] $Command,

        [Parameter(Mandatory)]
        [string[]] $Arguments
    )

    & $Command @Arguments
    if ($LASTEXITCODE -ne 0) {
        throw (
            "'$Command $($Arguments -join ' ')' failed with exit code " +
            "$LASTEXITCODE."
        )
    }
}

function ConvertTo-NormalizedContent {
    param(
        [Parameter(Mandatory)]
        [string] $Content
    )

    ($Content -replace "`r`n", "`n").TrimEnd()
}

function Install-RouterSkill {
    param(
        [Parameter(Mandatory)]
        [string] $Name,

        [Parameter(Mandatory)]
        [string] $Source,

        [Parameter(Mandatory)]
        [string] $ExpectedContent
    )

    $backup = $null
    $existingPath = $null
    $skills = @(& copilot skill list --json | ConvertFrom-Json)
    $existing = $skills | Where-Object name -eq $Name | Select-Object -First 1
    if ($existing) {
        $existingPath = [string] $existing.path
        $installedPath = Join-Path $existingPath 'SKILL.md'
        $actual = if (Test-Path $installedPath) {
            Get-Content $installedPath -Raw
        }
        else {
            ''
        }

        if (
            (ConvertTo-NormalizedContent $actual) -eq
            (ConvertTo-NormalizedContent $ExpectedContent)
        ) {
            Write-Output "Skill already current: $Name"
            return
        }

        if (-not $ForceSkills) {
            throw (
                "Installed skill '$Name' differs from the pinned source. " +
                'Re-run with -ForceSkills to back it up and replace it.'
            )
        }

        $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
        $backup = Join-Path (
            $HOME
        ) ".copilot\backups\adaptive-agent-router\$stamp\$Name"
        New-Item -ItemType Directory -Force -Path (
            Split-Path -Parent $backup
        ) | Out-Null
        Copy-Item $existingPath $backup -Recurse
        Invoke-Checked -Command 'copilot' -Arguments @(
            'skill', 'remove', $Name
        )
    }

    try {
        Invoke-Checked -Command 'copilot' -Arguments @(
            'skill', 'add', $Source
        )
    }
    catch {
        if ($backup -and $existingPath) {
            Remove-Item `
                $existingPath `
                -Recurse `
                -Force `
                -ErrorAction SilentlyContinue
            New-Item `
                -ItemType Directory `
                -Force `
                -Path (Split-Path -Parent $existingPath) |
                Out-Null
            Copy-Item $backup $existingPath -Recurse
            throw (
                "Skill update failed; restored previous '$Name'. " +
                $_.Exception.Message
            )
        }

        throw
    }
}

$repoRoot = Split-Path -Parent $PSScriptRoot
$instructionSource = Join-Path (
    $repoRoot
) 'instructions\adaptive-agent-router.instructions.md'
$dependencies = Get-Content (
    Join-Path $repoRoot 'dependencies.json'
) -Raw | ConvertFrom-Json

if (-not $SkipSkillInstall) {
    if (-not (Get-Command copilot -ErrorAction SilentlyContinue)) {
        throw 'GitHub Copilot CLI is required.'
    }

    $plugins = (& copilot plugin list 2>&1 | Out-String)
    $pluginMatch = [regex]::Match(
        $plugins,
        'superpowers[^\r\n]*\(v(?<version>\d+(?:\.\d+){1,3})\)'
    )
    if (-not $pluginMatch.Success) {
        throw (
            "Superpowers is not installed. Install '$(
                $dependencies.superpowers.plugin
            )' before continuing."
        )
    }

    $actualVersion = [version] $pluginMatch.Groups['version'].Value
    $minimumVersion = [version] $dependencies.superpowers.minimumVersion
    if ($actualVersion -lt $minimumVersion) {
        throw (
            "Superpowers $actualVersion is below required $minimumVersion."
        )
    }

    $routerSource = Join-Path (
        $repoRoot
    ) 'skills\adaptive-development-router\SKILL.md'
    Install-RouterSkill `
        -Name 'adaptive-development-router' `
        -Source $routerSource `
        -ExpectedContent (Get-Content $routerSource -Raw)

    foreach ($skill in $dependencies.skills) {
        $response = Invoke-WebRequest -Uri ([string] $skill.url)
        Install-RouterSkill `
            -Name ([string] $skill.name) `
            -Source ([string] $skill.url) `
            -ExpectedContent ([string] $response.Content)
    }
}

$destinationDirectory = Split-Path -Parent $InstructionDestination
New-Item -ItemType Directory -Force -Path $destinationDirectory | Out-Null

if (Test-Path $InstructionDestination) {
    $sourceContent = Get-Content $instructionSource -Raw
    $destinationContent = Get-Content $InstructionDestination -Raw
    if ($sourceContent -eq $destinationContent) {
        Write-Output 'Instructions already current.'
        return
    }

    if (-not $ForceInstructions) {
        throw (
            "Instruction file differs: '$InstructionDestination'. " +
            'Re-run with -ForceInstructions to back it up and replace it.'
        )
    }

    $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
    Copy-Item `
        $InstructionDestination `
        "$InstructionDestination.backup-$stamp"
}

Copy-Item $instructionSource $InstructionDestination -Force
Write-Output "Installed instructions: $InstructionDestination"

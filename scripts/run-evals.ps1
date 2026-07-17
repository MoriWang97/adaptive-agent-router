[CmdletBinding()]
param(
    [string] $Model = 'auto',
    [string[]] $Scenario,
    [string] $OutputDirectory,
    [switch] $RecordOnly
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$repoRoot = Split-Path -Parent $PSScriptRoot
Import-Module (Join-Path $PSScriptRoot 'EvalHarness.psm1') -Force

$scenarioPath = Join-Path $repoRoot 'evals\scenarios\routing.json'
$scenarios = @(Get-Content $scenarioPath -Raw | ConvertFrom-Json)
if ($Scenario) {
    $scenarios = @($scenarios | Where-Object id -in $Scenario)
}
if (-not $scenarios.Count) {
    throw 'No matching scenarios.'
}

$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
if (-not $OutputDirectory) {
    $OutputDirectory = Join-Path $repoRoot "evals\results\$stamp"
}
New-Item -ItemType Directory -Force -Path $OutputDirectory | Out-Null

$workspaceRoot = Join-Path (
    [IO.Path]::GetTempPath()
) "adaptive-agent-router-evals-$PID-$stamp"
New-Item -ItemType Directory -Force -Path $workspaceRoot | Out-Null

$instructionDirectory = Join-Path $repoRoot 'instructions'
$previousInstructions = $env:COPILOT_CUSTOM_INSTRUCTIONS_DIRS
$env:COPILOT_CUSTOM_INSTRUCTIONS_DIRS = $instructionDirectory

$failed = 0
try {
    foreach ($item in $scenarios) {
        $outputPath = Join-Path $OutputDirectory "$($item.id).jsonl"
        $workingDirectory = Join-Path (
            $workspaceRoot
        ) "$($item.id)-workspace"
        New-Item `
            -ItemType Directory `
            -Force `
            -Path $workingDirectory |
            Out-Null

        if ($item.PSObject.Properties.Name -contains 'files') {
            foreach ($property in $item.files.PSObject.Properties) {
                $filePath = Join-Path $workingDirectory $property.Name
                $parent = Split-Path -Parent $filePath
                New-Item -ItemType Directory -Force -Path $parent | Out-Null
                [IO.File]::WriteAllText($filePath, [string] $property.Value)
            }
        }

        $arguments = [Collections.Generic.List[string]]@(
            '-C', $workingDirectory,
            '-p', [string] $item.prompt,
            '--output-format', 'json',
            '--silent',
            '--no-auto-update',
            '--no-remote',
            '--disable-builtin-mcps',
            '--model', $Model
        )
        if (
            $item.PSObject.Properties.Name -contains 'toolMode' -and
            $item.toolMode -eq 'skill-only'
        ) {
            $arguments.Add('--available-tools=skill')
            $arguments.Add('--allow-tool=skill')
        }
        else {
            $arguments.Add('--allow-all-tools')
            $arguments.Add('--no-ask-user')
        }

        & copilot @($arguments) *> $outputPath
        if ($LASTEXITCODE -ne 0) {
            throw "Copilot failed for scenario '$($item.id)'."
        }

        $events = @(Read-CopilotEvents -Path $outputPath)
        $result = Test-RouterScenario `
            -Scenario $item `
            -Events $events `
            -WorkingDirectory $workingDirectory
        $result |
            ConvertTo-Json -Depth 10 |
            Set-Content (
                Join-Path $OutputDirectory "$($item.id).result.json"
            )

        if ($RecordOnly -or $result.Passed) {
            Write-Output "PASS $($item.id): $($result.Skills -join ', ')"
        }
        else {
            $failed++
            Write-Error (
                "FAIL $($item.id): " + ($result.Errors -join '; ')
            ) -ErrorAction Continue
        }
    }
}
finally {
    $env:COPILOT_CUSTOM_INSTRUCTIONS_DIRS = $previousInstructions
    Remove-Item `
        $workspaceRoot `
        -Recurse `
        -Force `
        -ErrorAction SilentlyContinue
}

if ($failed) {
    exit 1
}

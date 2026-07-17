$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$repoRoot = Split-Path -Parent $PSScriptRoot
$modulePath = Join-Path $repoRoot 'scripts\EvalHarness.psm1'
Import-Module $modulePath -Force

$tempFile = Join-Path ([IO.Path]::GetTempPath()) "router-events-$PID.jsonl"
@(
    '{"type":"tool.execution_start","data":{"toolName":"skill","arguments":{"skill":"adaptive-development-router"}}}'
    '{"type":"tool.execution_start","data":{"toolName":"skill","arguments":{"skill":"systematic-debugging"}}}'
    '{"type":"assistant.message","data":{"content":"Ready"}}'
) | Set-Content -Path $tempFile -Encoding utf8

try {
    $events = @(Read-CopilotEvents -Path $tempFile)
    $skills = @(Get-InvokedSkills -Events $events)

    if ($skills.Count -ne 2) {
        throw "Expected 2 skill calls, got $($skills.Count)."
    }
    if ($skills[0] -ne 'adaptive-development-router') {
        throw "Unexpected first skill: $($skills[0])."
    }

    $passing = [pscustomobject]@{
        id = 'bug'
        requiredSkills = @(
            'adaptive-development-router',
            'systematic-debugging'
        )
        forbiddenSkills = @('brainstorming')
        expectedFirstSkill = 'adaptive-development-router'
        maxSkillCalls = 2
        responsePattern = 'Ready'
    }
    $result = Test-RouterScenario -Scenario $passing -Events $events
    if (-not $result.Passed) {
        throw "Expected passing result: $($result.Errors -join '; ')"
    }

    $failing = [pscustomobject]@{
        id = 'wrong-route'
        requiredSkills = @('brainstorming')
        forbiddenSkills = @('systematic-debugging')
        expectedFirstSkill = 'brainstorming'
        maxSkillCalls = 1
        responsePattern = ''
    }
    $result = Test-RouterScenario -Scenario $failing -Events $events
    if ($result.Passed) {
        throw 'Expected the wrong-route scenario to fail.'
    }

    Write-Output 'EvalHarness.Tests.ps1: PASS'
}
finally {
    Remove-Item $tempFile -ErrorAction SilentlyContinue
}

Set-StrictMode -Version Latest

function Read-CopilotEvents {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string] $Path
    )

    foreach ($line in Get-Content -Path $Path) {
        if ([string]::IsNullOrWhiteSpace($line)) {
            continue
        }

        try {
            $line | ConvertFrom-Json -Depth 100
        }
        catch {
            throw "Invalid Copilot JSONL event in '$Path': $line"
        }
    }
}

function Get-InvokedSkills {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [object[]] $Events
    )

    foreach ($event in $Events) {
        if (
            $event.type -eq 'tool.execution_start' -and
            $event.data.toolName -eq 'skill'
        ) {
            [string] $event.data.arguments.skill
        }
    }
}

function Test-RouterScenario {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [pscustomobject] $Scenario,

        [Parameter(Mandatory)]
        [object[]] $Events,

        [string] $WorkingDirectory
    )

    $skills = @(Get-InvokedSkills -Events $Events)
    $messages = @(
        $Events |
            Where-Object type -eq 'assistant.message' |
            ForEach-Object { [string] $_.data.content }
    )
    $response = $messages -join "`n"
    $errors = [Collections.Generic.List[string]]::new()

    foreach ($required in @($Scenario.requiredSkills)) {
        if ($required -notin $skills) {
            $errors.Add("Missing required skill '$required'.")
        }
    }

    foreach ($forbidden in @($Scenario.forbiddenSkills)) {
        if ($forbidden -in $skills) {
            $errors.Add("Invoked forbidden skill '$forbidden'.")
        }
    }

    if (
        $Scenario.expectedFirstSkill -and
        ($skills.Count -eq 0 -or $skills[0] -ne $Scenario.expectedFirstSkill)
    ) {
        $actual = if ($skills.Count) { $skills[0] } else { '<none>' }
        $errors.Add(
            "Expected first skill '$($Scenario.expectedFirstSkill)', got '$actual'."
        )
    }

    if ($skills.Count -gt [int] $Scenario.maxSkillCalls) {
        $errors.Add(
            "Expected at most $($Scenario.maxSkillCalls) skill calls, got $($skills.Count)."
        )
    }

    if (
        $Scenario.responsePattern -and
        $response -notmatch $Scenario.responsePattern
    ) {
        $errors.Add(
            "Response did not match '$($Scenario.responsePattern)'."
        )
    }

    if (
        $WorkingDirectory -and
        $Scenario.PSObject.Properties.Name -contains 'expectedFiles'
    ) {
        foreach ($property in $Scenario.expectedFiles.PSObject.Properties) {
            $path = Join-Path $WorkingDirectory $property.Name
            if (-not (Test-Path $path -PathType Leaf)) {
                $errors.Add("Expected file '$($property.Name)' was not created.")
                continue
            }

            $actual = (Get-Content $path -Raw).TrimEnd("`r", "`n")
            $expected = ([string] $property.Value).TrimEnd("`r", "`n")
            if ($actual -ne $expected) {
                $errors.Add("File '$($property.Name)' has unexpected content.")
            }
        }
    }

    [pscustomobject]@{
        Scenario = [string] $Scenario.id
        Passed = $errors.Count -eq 0
        Skills = $skills
        Response = $response
        Errors = @($errors)
    }
}

Export-ModuleMember -Function @(
    'Read-CopilotEvents',
    'Get-InvokedSkills',
    'Test-RouterScenario'
)

<#
.SYNOPSIS
    Runs Godot headless import and Dawnwire headless tests.

.EXAMPLE
    .\tools\run_tests.ps1 -ImportOnly
    .\tools\run_tests.ps1 -Tests _cutscene_gestures,_knockdown
    .\tools\run_tests.ps1 -Match forest
    .\tools\run_tests.ps1 -Suite prologue
    .\tools\run_tests.ps1 -Suite all -RetryFlaky
#>
[CmdletBinding()]
param(
    [string[]]$Tests = @(),
    [string]$Match = "",
    [ValidateSet("", "prologue", "all")]
    [string]$Suite = "",
    [switch]$ImportOnly,
    [switch]$SkipImport,
    [switch]$RetryFlaky,
    [switch]$ShowOutput,
    [string]$GodotPath = ""
)

$ErrorActionPreference = "Continue"
$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path

function Resolve-GodotBinary {
    param([string]$Override)
    if ($Override -and (Test-Path $Override)) { return $Override }
    if ($env:GODOT_BIN -and (Test-Path $env:GODOT_BIN)) { return $env:GODOT_BIN }
    $cmd = Get-Command godot -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    $known = @(
        "D:\Godot\Godot_v4.7.2-stable_win64_console.exe",
        "D:\Godot\Godot_v4.7.2-stable_win64.exe"
    )
    foreach ($p in $known) {
        if (Test-Path $p) { return $p }
    }
    if (Test-Path "D:\Godot") {
        $found = Get-ChildItem "D:\Godot" -Filter "*godot*console*.exe" -ErrorAction SilentlyContinue |
            Sort-Object Name -Descending | Select-Object -First 1
        if ($found) { return $found.FullName }
    }
    throw "Could not locate Godot binary. Add 'godot' to PATH, set GODOT_BIN, or pass -GodotPath."
}

function Is-RecorderOrSim {
    param([string]$BaseName)
    if ($BaseName -in @("_camspeed", "_camp", "_camp_talks")) { return $false }
    if ($BaseName -like "_shot*") { return $true }
    if ($BaseName -like "_gif*") { return $true }
    if ($BaseName -eq "_cam") { return $true }
    if ($BaseName -like "*sim") { return $true }
    return $false
}

$KnownFlaky = @("_aidodge", "_mage_moves", "_monk_moves", "_cutscene_limbs", "_ragdoll_getup", "_knockdown", "_steer")
$Godot = Resolve-GodotBinary -Override $GodotPath
Write-Host "Godot: $Godot"

# 1. Headless import / parse check
if (-not $SkipImport) {
    Write-Host "`n[IMPORT] Running --headless --import..."
    $importOut = & $Godot --path $RepoRoot --headless --import 2>&1 | Out-String
    $importExit = $LASTEXITCODE
    $importErrs = $importOut -split "`r?`n" | Where-Object { $_ -match "SCRIPT ERROR|Parse Error|ERROR:" }
    if ($importExit -ne 0 -or $importErrs.Count -gt 0) {
        Write-Host "[IMPORT] FAILED (exit $importExit)" -ForegroundColor Red
        $importErrs | Select-Object -First 20 | ForEach-Object { Write-Host "  $_" -ForegroundColor Red }
        exit 1
    }
    Write-Host "[IMPORT] OK" -ForegroundColor Green
}

if ($ImportOnly) {
    exit 0
}

# 2. Build test list
$TestDir = Join-Path $RepoRoot "tests"
$Selected = New-Object System.Collections.Generic.List[string]

if ($Tests.Count -gt 0) {
    foreach ($entry in $Tests) {
        foreach ($t in ($entry -split ",")) {
            $clean = $t.Trim()
            if ($clean -eq "") { continue }
            $clean = $clean -replace "\.gd$", ""
            if (-not $clean.StartsWith("_")) { $clean = "_" + $clean }
            $path = Join-Path $TestDir ($clean + ".gd")
            if (-not (Test-Path $path)) {
                Write-Host "Test not found: tests/$clean.gd" -ForegroundColor Red
                exit 1
            }
            $Selected.Add($clean)
        }
    }
} elseif ($Suite -eq "prologue") {
    $Selected.Add("_prologue_run")
    $Selected.Add("_chapters")
} elseif ($Suite -eq "all" -or $Match -ne "") {
    $allFiles = Get-ChildItem $TestDir -Filter "_*.gd" | Sort-Object Name
    foreach ($f in $allFiles) {
        $base = [System.IO.Path]::GetFileNameWithoutExtension($f.Name)
        if (Is-RecorderOrSim -BaseName $base) { continue }
        if ($Match -ne "" -and $base -notlike "*$Match*") { continue }
        $Selected.Add($base)
    }
} else {
    Write-Host "No tests selected. Pass -Tests, -Match, -Suite (prologue|all), or -ImportOnly." -ForegroundColor Yellow
    exit 0
}

if ($Selected.Count -eq 0) {
    Write-Host "No matching tests found." -ForegroundColor Yellow
    exit 0
}

function Invoke-SingleTest {
    param([string]$BaseName)
    $rel = "tests/$BaseName.gd"
    $raw = & $Godot --path $RepoRoot --headless --audio-driver Dummy --fixed-fps 60 -s $rel 2>&1 | Out-String
    $code = $LASTEXITCODE
    $lines = $raw -split "`r?`n"
    $scriptErrs = @($lines | Where-Object { $_ -match "SCRIPT ERROR|Parse Error" })

    $passed = $false
    $summary = ""
    if ($BaseName -eq "_tut") {
        $tutOk = ($lines | Where-Object { $_ -match "Tutorial complete!" }).Count -gt 0
        $passed = ($code -eq 0 -and $tutOk -and $scriptErrs.Count -eq 0)
        $summary = if ($tutOk) { "Tutorial complete!" } else { "missing 'Tutorial complete!' (exit $code)" }
    } else {
        $failsLine = ($lines | Where-Object { $_ -match "FAILS:\s*(\d+)" } | Select-Object -Last 1)
        if ($failsLine -and $failsLine -match "FAILS:\s*(\d+)") {
            $n = [int]$Matches[1]
            $passed = ($code -eq 0 -and $n -eq 0 -and $scriptErrs.Count -eq 0)
            $summary = "FAILS: $n"
        } else {
            $passed = $false
            $summary = "no FAILS line (exit $code)"
        }
    }

    return [PSCustomObject]@{
        Name       = $BaseName
        Passed     = $passed
        Summary    = $summary
        ScriptErrs = $scriptErrs
        Raw        = $raw
    }
}

Write-Host "`n[TESTS] Running $($Selected.Count) test(s)..."
$Failed = New-Object System.Collections.Generic.List[object]
$RetriedPassed = New-Object System.Collections.Generic.List[string]
$PassCount = 0

foreach ($name in $Selected) {
    $res = Invoke-SingleTest -BaseName $name
    if (-not $res.Passed -and $RetryFlaky -and ($KnownFlaky -contains $name)) {
        Write-Host ("  [RETRY] {0,-28} ({1})" -f $name, $res.Summary) -ForegroundColor Yellow
        $res = Invoke-SingleTest -BaseName $name
        if ($res.Passed) {
            $RetriedPassed.Add($name)
        }
    }

    if ($res.Passed) {
        $PassCount++
        Write-Host ("  [PASS]  {0,-28} {1}" -f $name, $res.Summary) -ForegroundColor Green
    } else {
        $Failed.Add($res)
        Write-Host ("  [FAIL]  {0,-28} {1}" -f $name, $res.Summary) -ForegroundColor Red
        if ($ShowOutput -or $Selected.Count -le 10) {
            $failLines = $res.Raw -split "`r?`n" | Where-Object { $_ -match "FAIL|SCRIPT ERROR|Parse Error|ERROR:" }
            $failLines | Select-Object -First 15 | ForEach-Object { Write-Host "          $_" -ForegroundColor DarkRed }
        }
    }
}

Write-Host "`n[SUMMARY] Passed: $PassCount / $($Selected.Count) | Failed: $($Failed.Count)"
if ($RetriedPassed.Count -gt 0) {
    Write-Host ("  Passed on flaky retry: " + ($RetriedPassed -join ", ")) -ForegroundColor Yellow
}
if ($Failed.Count -gt 0) {
    Write-Host ("  Failed: " + (($Failed | ForEach-Object { $_.Name }) -join ", ")) -ForegroundColor Red
    exit 1
}
exit 0

param(
    [string]$Endpoint = "http://127.0.0.1:8091",
    [string]$Blazium = ""
)

$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)

function Find-Blazium {
    param([string]$Hint)
    if ($Hint -and (Test-Path $Hint)) {
        return (Resolve-Path $Hint).Path
    }
    if ($env:BLAZIUM_BIN -and (Test-Path $env:BLAZIUM_BIN)) {
        return (Resolve-Path $env:BLAZIUM_BIN).Path
    }
    $candidates = @(
        (Join-Path $Root "..\base_blazium\bin\blazium.windows.editor.tests.x86_64.console.exe"),
        (Join-Path $Root "..\base_blazium\bin\blazium.windows.editor.x86_64.console.exe"),
        (Join-Path $Root "..\base_blazium\bin\blazium.windows.editor.tests.x86_64.exe"),
        "blazium"
    )
    foreach ($c in $candidates) {
        if ($c -eq "blazium") {
            $cmd = Get-Command blazium -ErrorAction SilentlyContinue
            if ($cmd) { return $cmd.Source }
            continue
        }
        if (Test-Path $c) {
            return (Resolve-Path $c).Path
        }
    }
    throw "Blazium binary not found. Set BLAZIUM_BIN or pass -Blazium."
}

$health = "$Endpoint/health"
$deadline = (Get-Date).AddMinutes(2)
do {
    try {
        $resp = Invoke-WebRequest -Uri $health -UseBasicParsing -TimeoutSec 3
        if ($resp.StatusCode -eq 200) { break }
    } catch {
        if ((Get-Date) -ge $deadline) { throw "Timed out waiting for $health" }
        Start-Sleep -Seconds 2
    }
} while ((Get-Date) -lt $deadline)

$bin = Find-Blazium -Hint $Blazium
$env:ANALYTICS_LIVE = "1"
$env:ANALYTICS_ENDPOINT = $Endpoint
Write-Host "Running $bin --headless --path $Root -s run_tests.gd"
& $bin --headless --path $Root -s run_tests.gd
if ($LASTEXITCODE -ne 0) {
    throw "module tests failed with exit $LASTEXITCODE"
}

$list = Invoke-RestMethod -Uri "$Endpoint/v1/events?app_id=analytics-module-test&build_id=dev-local" -TimeoutSec 10
$events = @()
if ($list.events) { $events = $list.events }
elseif ($list -is [System.Array]) { $events = $list }
if ($events.Count -lt 1) {
    throw "Server returned no events for analytics-module-test / dev-local"
}
Write-Host "Server has $($events.Count) event(s) for analytics-module-test."

$ErrorActionPreference = "Stop"
$PSNativeCommandUseErrorActionPreference = $false

Write-Host "Starting CrunchCo deployment..." -ForegroundColor Cyan
Write-Host "The first run downloads and builds several images, so please be patient." -ForegroundColor DarkGray

docker compose up -d --build

if ($LASTEXITCODE -ne 0) {
    throw "Docker Compose startup failed."
}

Write-Host "Waiting for SCO and IRIS to start (this can take a few minutes)" -ForegroundColor Yellow -NoNewline

$deadline = (Get-Date).AddMinutes(10)
$ready = $false

while ((Get-Date) -lt $deadline) {
    $output = cmd.exe /d /c "docker compose exec -T sco iris session IRIS < scripts\ready.mac" 2>&1
    $exitCode = $LASTEXITCODE

    if ($exitCode -eq 0 -and (($output -join "`n") -match "CRUNCHCO_IRIS_READY")) {
        $ready = $true
        break
    }

    Write-Host "." -NoNewline -ForegroundColor Yellow
    Start-Sleep -Seconds 10
}
Write-Host ""

if (-not $ready) {
    throw "SCO did not become ready within 10 minutes."
}

Write-Host "IRIS is ready. Importing classes and datasets..." -ForegroundColor Green
Write-Host "This step takes a few minutes on the first run. It is working, please do not close this window." -ForegroundColor Yellow

# ---------------------------------------------------------------------------
# Run the bootstrap in the background so the screen can show progress.
# ---------------------------------------------------------------------------
$workDir = (Get-Location).Path
$job = Start-Job -ArgumentList $workDir -ScriptBlock {
    param($dir)
    Set-Location $dir
    cmd.exe /d /c "docker compose exec -T sco iris session IRIS < scripts\bootstrap.mac" 2>&1
    "CRUNCHCO_EXITCODE=$LASTEXITCODE"
}

# Friendly messages, each shown once when the matching line appears in the output.
$milestones = [ordered]@{
    'Load of directory started'            = 'Importing CrunchCo classes...'
    'Compilation finished'                 = 'Classes compiled.'
    'CRUNCHCO DATASET IMPORT'              = 'Loading the 17 CSV datasets...'
    'SSL config'                           = 'Configuring SSL for the weather API...'
    'Web application'                      = 'Creating the /crunchco-api web application...'
    'CrunchCo SQL permissions configured'  = 'API permissions set.'
    'Custom Issue columns configured'      = 'Issue model extended.'
    'Production start/update'              = 'Humidity integration started.'
    'KPIs'                                 = 'KPIs loaded.'
    'Task configured'                      = 'Scheduled tasks configured.'
}

$lines = New-Object System.Collections.Generic.List[string]
$printed = @{}
$script:datasetCount = 0
$spinner = '|', '/', '-', '\'
$tick = 0
$started = Get-Date

function Clear-Spinner {
    Write-Host ("`r" + (" " * 70) + "`r") -NoNewline
}

function Show-Milestone([string]$text) {
    if ($text -match '^Loading (SC\.Data\.\w+) \.\.\.') {
        $script:datasetCount++
        Clear-Spinner
        Write-Host ("  [{0}/17] {1}" -f $script:datasetCount, $Matches[1]) -ForegroundColor Gray
        return
    }
    foreach ($key in $milestones.Keys) {
        if (-not $printed.ContainsKey($key) -and $text -like "*$key*") {
            $printed[$key] = $true
            Clear-Spinner
            Write-Host ("  " + $milestones[$key]) -ForegroundColor Green
            return
        }
    }
}

function Receive-Progress {
    foreach ($item in @(Receive-Job -Job $job)) {
        $text = "$item"
        $lines.Add($text)
        Show-Milestone $text
    }
}

while ($job.State -eq 'Running') {
    Receive-Progress
    $elapsed = (Get-Date) - $started
    $frame = $spinner[$tick % 4]
    $tick++
    Write-Host ("`r  {0} Working... {1:mm\:ss} elapsed" -f $frame, $elapsed) -NoNewline -ForegroundColor Yellow
    Start-Sleep -Milliseconds 300
}
Receive-Progress
Clear-Spinner
Remove-Job -Job $job -Force

# ---------------------------------------------------------------------------
# Check the result
# ---------------------------------------------------------------------------
$allText = $lines -join "`n"
$exitCode = 0
if ($allText -match 'CRUNCHCO_EXITCODE=(\d+)') { $exitCode = [int]$Matches[1] }

$lines | Set-Content -Path "setup.log"

if ($exitCode -ne 0 -or ($allText -notmatch 'CRUNCHCO_BOOTSTRAP_COMPLETE')) {
    Write-Host ""
    Write-Host "Setup output (also saved in setup.log):" -ForegroundColor Red
    $lines | ForEach-Object { Write-Host $_ }
    throw "CrunchCo bootstrap failed. Check the output above."
}

$total = (Get-Date) - $started
Write-Host ("  Import finished in {0:mm\:ss}." -f $total) -ForegroundColor Green

Write-Host ""

Write-Host "========================================================" -ForegroundColor Cyan
Write-Host "  OPEN THE APPLICATION" -ForegroundColor Cyan
Write-Host "========================================================" -ForegroundColor Cyan
Write-Host "  Dashboard         : " -NoNewline -ForegroundColor White
Write-Host "http://localhost:8080" -ForegroundColor Cyan
Write-Host "  SCO Workbench     : " -NoNewline -ForegroundColor White
Write-Host "http://localhost:3000" -ForegroundColor Cyan
Write-Host "  Management Portal : " -NoNewline -ForegroundColor White
Write-Host "http://localhost:18073/csp/sys/UtilHome.csp" -ForegroundColor Cyan
Write-Host ""
Write-Host "  LOGIN CREDENTIALS" -ForegroundColor Yellow
Write-Host "  Username : " -NoNewline -ForegroundColor White
Write-Host "SuperUser" -ForegroundColor Yellow
Write-Host "  Password : " -NoNewline -ForegroundColor White
Write-Host "sys" -ForegroundColor Yellow
Write-Host "========================================================" -ForegroundColor Cyan
Write-Host "CrunchCo setup completed!" -ForegroundColor Green
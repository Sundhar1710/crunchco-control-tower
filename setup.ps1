
$ErrorActionPreference = "Stop"
$PSNativeCommandUseErrorActionPreference = $false

Write-Host "Starting CrunchCo deployment..." -ForegroundColor Cyan

docker compose up -d --build

if ($LASTEXITCODE -ne 0) {
    throw "Docker Compose startup failed."
}

Write-Host "Waiting for SCO and IRIS..." -ForegroundColor Yellow

$deadline = (Get-Date).AddMinutes(10)
$ready = $false

while ((Get-Date) -lt $deadline) {
    $output = cmd.exe /d /c "docker compose exec -T sco iris session IRIS < scripts\ready.mac" 2>&1
    $exitCode = $LASTEXITCODE

    if ($exitCode -eq 0 -and (($output -join "`n") -match "CRUNCHCO_IRIS_READY")) {
        $ready = $true
        break
    }

    Start-Sleep -Seconds 10
}

if (-not $ready) {
    throw "SCO did not become ready within 10 minutes."
}

Write-Host "IRIS is ready. Importing classes and datasets..." -ForegroundColor Green

$output = cmd.exe /d /c "docker compose exec -T sco iris session IRIS < scripts\bootstrap.mac" 2>&1
$exitCode = $LASTEXITCODE
$output | ForEach-Object { Write-Host $_ }
$output | Set-Content -Path "setup.log"

if ($exitCode -ne 0 -or (($output -join "`n") -notmatch "CRUNCHCO_BOOTSTRAP_COMPLETE")) {
    throw "CrunchCo bootstrap failed. Check the output above."
}

Write-Host ""
Write-Host "CrunchCo setup completed!" -ForegroundColor Green

docker compose ps

Write-Host "CrunchCo setup completed!" -ForegroundColor Green

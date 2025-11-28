# Run LAN Call App on Android Emulator

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "   LAN Call App - Android Launcher     " -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# Check if emulator is already running
$runningDevices = flutter devices 2>&1 | Out-String
if ($runningDevices -match "emulator") {
    Write-Host "✓ Android emulator is already running" -ForegroundColor Green
} else {
    Write-Host "Starting Android emulator..." -ForegroundColor Yellow
    Start-Process -FilePath "flutter" -ArgumentList "emulators", "--launch", "Medium_Phone_API_36.0" -NoNewWindow
    Write-Host "Waiting for emulator to boot (30 seconds)..." -ForegroundColor Yellow
    Start-Sleep -Seconds 30
}

Write-Host ""
Write-Host "Available devices:" -ForegroundColor Cyan
flutter devices

Write-Host ""
Write-Host "Building and running app..." -ForegroundColor Yellow
Write-Host ""

flutter run

Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan

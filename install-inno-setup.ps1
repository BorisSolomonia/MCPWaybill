#!/usr/bin/env pwsh
# Install Inno Setup 6 (required for building the installer)

$ErrorActionPreference = "Stop"

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  Installing Inno Setup 6               " -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# Check if already installed
$innoSetupPath = "C:\Program Files (x86)\Inno Setup 6\ISCC.exe"
if (Test-Path $innoSetupPath) {
    Write-Host "[OK] Inno Setup 6 is already installed" -ForegroundColor Green
    Write-Host "  Location: $innoSetupPath" -ForegroundColor Gray
    Write-Host ""
    Write-Host "You can now build the installer with:" -ForegroundColor Yellow
    Write-Host "  npm run installer" -ForegroundColor White
    exit 0
}

Write-Host "[1/3] Downloading Inno Setup 6..." -ForegroundColor Yellow

# Download Inno Setup
$innoSetupUrl = "https://jrsoftware.org/download.php/is.exe"
$installerPath = "$env:TEMP\InnoSetupInstaller.exe"

try {
    $ProgressPreference = 'SilentlyContinue'
    Invoke-WebRequest -Uri $innoSetupUrl -OutFile $installerPath -UseBasicParsing
    Write-Host "[OK] Downloaded Inno Setup installer" -ForegroundColor Green
} catch {
    Write-Host "[ERROR] Failed to download Inno Setup" -ForegroundColor Red
    Write-Host "  Error: $_" -ForegroundColor Gray
    Write-Host ""
    Write-Host "Please download manually from:" -ForegroundColor Yellow
    Write-Host "  https://jrsoftware.org/isdl.php" -ForegroundColor White
    Write-Host ""
    exit 1
}

Write-Host "[2/3] Installing Inno Setup 6..." -ForegroundColor Yellow
Write-Host "  This will open the Inno Setup installer" -ForegroundColor Gray
Write-Host "  Please follow the installation wizard" -ForegroundColor Gray
Write-Host ""

# Run the installer
Start-Process -FilePath $installerPath -Wait

Write-Host "[3/3] Verifying installation..." -ForegroundColor Yellow

if (Test-Path $innoSetupPath) {
    Write-Host "[OK] Inno Setup 6 installed successfully" -ForegroundColor Green
    Write-Host ""
    Write-Host "========================================" -ForegroundColor Green
    Write-Host "  SUCCESS!                              " -ForegroundColor Green
    Write-Host "========================================" -ForegroundColor Green
    Write-Host ""
    Write-Host "You can now build the installer with:" -ForegroundColor Yellow
    Write-Host "  npm run installer" -ForegroundColor White
    Write-Host ""

    # Clean up
    Remove-Item $installerPath -ErrorAction SilentlyContinue
} else {
    Write-Host "[WARNING] Inno Setup may not be installed" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "If you completed the installation, try running:" -ForegroundColor Gray
    Write-Host "  npm run installer" -ForegroundColor White
    Write-Host ""
    Write-Host "If it fails, please install Inno Setup manually from:" -ForegroundColor Yellow
    Write-Host "  https://jrsoftware.org/isdl.php" -ForegroundColor White
    Write-Host ""
}

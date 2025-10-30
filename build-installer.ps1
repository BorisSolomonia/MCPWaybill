#!/usr/bin/env pwsh
# Build Windows Installer for RS.ge Waybill MCP Server
# Requires Inno Setup to be installed

$ErrorActionPreference = "Stop"

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  Building Windows Installer            " -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# 1. Check if Inno Setup is installed
Write-Host "[1/4] Checking for Inno Setup..." -ForegroundColor Yellow

$innoSetupPath = "C:\Program Files (x86)\Inno Setup 6\ISCC.exe"
$innoSetupPath5 = "C:\Program Files (x86)\Inno Setup 5\ISCC.exe"

if (Test-Path $innoSetupPath) {
    Write-Host "[OK] Found Inno Setup 6" -ForegroundColor Green
    $iscc = $innoSetupPath
} elseif (Test-Path $innoSetupPath5) {
    Write-Host "[OK] Found Inno Setup 5" -ForegroundColor Green
    $iscc = $innoSetupPath5
} else {
    Write-Host "[ERROR] Inno Setup is not installed" -ForegroundColor Red
    Write-Host ""
    Write-Host "Please download and install Inno Setup from:" -ForegroundColor Yellow
    Write-Host "  https://jrsoftware.org/isdl.php" -ForegroundColor White
    Write-Host ""
    Write-Host "After installation, run this script again." -ForegroundColor Gray
    exit 1
}

# 2. Build the project
Write-Host "[2/4] Building project..." -ForegroundColor Yellow
npm run build

if ($LASTEXITCODE -ne 0) {
    Write-Host "[ERROR] Build failed" -ForegroundColor Red
    exit 1
}

Write-Host "[OK] Project built successfully" -ForegroundColor Green

# 3. Compile the installer
Write-Host "[3/4] Compiling installer with Inno Setup..." -ForegroundColor Yellow

if (-not (Test-Path "installer.iss")) {
    Write-Host "[ERROR] installer.iss not found" -ForegroundColor Red
    exit 1
}

# Create output directory if it doesn't exist
if (-not (Test-Path "installer-output")) {
    New-Item -ItemType Directory -Path "installer-output" | Out-Null
}

# Compile the installer
& $iscc "installer.iss"

if ($LASTEXITCODE -ne 0) {
    Write-Host "[ERROR] Installer compilation failed" -ForegroundColor Red
    exit 1
}

Write-Host "[OK] Installer compiled successfully" -ForegroundColor Green

# 4. Show results
Write-Host "[4/4] Verifying output..." -ForegroundColor Yellow

$installerPath = "installer-output\RS-Waybill-MCP-Setup.exe"
if (Test-Path $installerPath) {
    $fileSize = [math]::Round((Get-Item $installerPath).Length / 1MB, 2)
    Write-Host "[OK] Installer created successfully" -ForegroundColor Green
    Write-Host ""
    Write-Host "========================================" -ForegroundColor Green
    Write-Host "  SUCCESS!                              " -ForegroundColor Green
    Write-Host "========================================" -ForegroundColor Green
    Write-Host ""
    Write-Host "Installer details:" -ForegroundColor Cyan
    Write-Host "  File: $installerPath" -ForegroundColor White
    Write-Host "  Size: $fileSize MB" -ForegroundColor White
    Write-Host ""
    Write-Host "To distribute:" -ForegroundColor Yellow
    Write-Host "  1. Share the RS-Waybill-MCP-Setup.exe file with users" -ForegroundColor White
    Write-Host "  2. Users double-click the installer and follow the wizard" -ForegroundColor White
    Write-Host "  3. Done!" -ForegroundColor White
    Write-Host ""
    Write-Host "To test the installer:" -ForegroundColor Yellow
    Write-Host "  Run: .\installer-output\RS-Waybill-MCP-Setup.exe" -ForegroundColor Gray
    Write-Host ""
} else {
    Write-Host "[ERROR] Installer file not found at expected location" -ForegroundColor Red
    exit 1
}

# Check if Virtualization is Enabled
# Run this after enabling virtualization in BIOS

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  Virtualization Check Tool             " -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

Write-Host "Checking system virtualization..." -ForegroundColor Yellow
Write-Host ""

# Method 1: Check with systeminfo
$systemInfo = systeminfo
$vmLine = $systemInfo | Select-String -Pattern "Virtualization Enabled In Firmware"

if ($vmLine) {
    $enabled = $vmLine -match "Yes"

    if ($enabled) {
        Write-Host "[OK] Virtualization is ENABLED" -ForegroundColor Green
        Write-Host ""
        Write-Host "You can now install Docker Desktop successfully!" -ForegroundColor White
        Write-Host ""
        Write-Host "Next steps:" -ForegroundColor Yellow
        Write-Host "  1. Run the RS-Waybill-MCP-Setup.exe installer" -ForegroundColor White
        Write-Host "  2. Docker Desktop will install and start correctly" -ForegroundColor White
        Write-Host ""
    } else {
        Write-Host "[ERROR] Virtualization is DISABLED" -ForegroundColor Red
        Write-Host ""
        Write-Host "Please enable virtualization in BIOS:" -ForegroundColor Yellow
        Write-Host "  1. Restart computer and enter BIOS (press F2/F12/Del during boot)" -ForegroundColor White
        Write-Host "  2. Find 'Virtualization Technology' or 'Intel VT-x' or 'AMD-V'" -ForegroundColor White
        Write-Host "  3. Set to 'Enabled'" -ForegroundColor White
        Write-Host "  4. Save and exit BIOS" -ForegroundColor White
        Write-Host "  5. Run this script again to verify" -ForegroundColor White
        Write-Host ""
    }
} else {
    Write-Host "[WARNING] Could not detect virtualization status" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "Try this alternative check:" -ForegroundColor Yellow
}

# Method 2: Check Hyper-V status
Write-Host ""
Write-Host "Hyper-V Status:" -ForegroundColor Cyan
$hyperv = Get-WindowsOptionalFeature -FeatureName Microsoft-Hyper-V-All -Online -ErrorAction SilentlyContinue

if ($hyperv) {
    if ($hyperv.State -eq "Enabled") {
        Write-Host "  [OK] Hyper-V is enabled" -ForegroundColor Green
    } else {
        Write-Host "  [INFO] Hyper-V is disabled (will be enabled by Docker installer)" -ForegroundColor Gray
    }
} else {
    Write-Host "  [INFO] Hyper-V check not available on this system" -ForegroundColor Gray
}

Write-Host ""
Write-Host "Full System Info:" -ForegroundColor Cyan
$systemInfo | Select-String -Pattern "Hyper-V", "Virtualization"

Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  Check Complete                        " -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

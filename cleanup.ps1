#!/usr/bin/env pwsh
# Cleanup script for interrupted RS.ge Waybill MCP Server installation
# This script removes temporary files and partial installations

$ErrorActionPreference = "Continue"

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  Installation Cleanup Tool             " -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "This script will remove files from interrupted installation." -ForegroundColor Yellow
Write-Host "It's safe to run this script multiple times." -ForegroundColor Gray
Write-Host ""

$itemsToClean = @()

# 1. Check for temporary installers
Write-Host "[1/5] Checking for temporary installer files..." -ForegroundColor Yellow

$dockerInstaller = "$env:TEMP\DockerDesktopInstaller.exe"
if (Test-Path $dockerInstaller) {
    $itemsToClean += @{Path=$dockerInstaller; Name="Docker installer"; Type="Temp"}
    Write-Host "  Found: Docker installer in temp folder" -ForegroundColor Gray
}

$claudeInstaller = "$env:TEMP\ClaudeSetup.exe"
if (Test-Path $claudeInstaller) {
    $itemsToClean += @{Path=$claudeInstaller; Name="Claude installer"; Type="Temp"}
    Write-Host "  Found: Claude installer in temp folder" -ForegroundColor Gray
}

if ($itemsToClean.Count -eq 0) {
    Write-Host "  No temporary installers found" -ForegroundColor Green
}

# 2. Check for .env file
Write-Host "[2/5] Checking for configuration files..." -ForegroundColor Yellow

if (Test-Path ".env") {
    $itemsToClean += @{Path=".env"; Name=".env configuration file"; Type="Config"}
    Write-Host "  Found: .env file (contains credentials)" -ForegroundColor Gray
}

# 3. Check for Docker containers and images
Write-Host "[3/5] Checking for Docker containers..." -ForegroundColor Yellow

try {
    $container = docker ps -a --filter "name=rs-waybill-mcp" --format "{{.Names}}" 2>$null
    if ($container) {
        $itemsToClean += @{Path="docker-container"; Name="Docker container (rs-waybill-mcp)"; Type="Docker"}
        Write-Host "  Found: Docker container 'rs-waybill-mcp'" -ForegroundColor Gray
    }

    $image = docker images --filter "reference=mcpwaybill*" --format "{{.Repository}}" 2>$null
    if ($image) {
        $itemsToClean += @{Path="docker-image"; Name="Docker image"; Type="Docker"}
        Write-Host "  Found: Docker image for MCP server" -ForegroundColor Gray
    }

    if (-not $container -and -not $image) {
        Write-Host "  No Docker containers or images found" -ForegroundColor Green
    }
} catch {
    Write-Host "  Could not check Docker (Docker may not be running)" -ForegroundColor Gray
}

# 4. Check for Claude Desktop configuration
Write-Host "[4/5] Checking for Claude Desktop configuration..." -ForegroundColor Yellow

$claudeConfig = "$env:APPDATA\Claude\claude_desktop_config.json"
if (Test-Path $claudeConfig) {
    try {
        $config = Get-Content $claudeConfig -Raw | ConvertFrom-Json
        if ($config.mcpServers."rs-waybill") {
            $itemsToClean += @{Path=$claudeConfig; Name="Claude Desktop config (rs-waybill entry)"; Type="Config"}
            Write-Host "  Found: rs-waybill configuration in Claude Desktop" -ForegroundColor Gray
        }
    } catch {
        Write-Host "  Could not read Claude Desktop config" -ForegroundColor Gray
    }
}

if ($itemsToClean | Where-Object { $_.Type -eq "Config" -and $_.Path -eq $claudeConfig }) {
    # Already added
} else {
    Write-Host "  No Claude Desktop configuration found" -ForegroundColor Green
}

# 5. Check for log files
Write-Host "[5/5] Checking for log files..." -ForegroundColor Yellow

if (Test-Path "logs") {
    $itemsToClean += @{Path="logs"; Name="Log directory"; Type="Logs"}
    Write-Host "  Found: logs directory" -ForegroundColor Gray
} else {
    Write-Host "  No log files found" -ForegroundColor Green
}

Write-Host ""

# Summary
if ($itemsToClean.Count -eq 0) {
    Write-Host "========================================" -ForegroundColor Green
    Write-Host "No cleanup needed!" -ForegroundColor Green
    Write-Host "========================================" -ForegroundColor Green
    Write-Host ""
    Write-Host "Your system is clean. You can run the installer again." -ForegroundColor White
    exit 0
}

Write-Host "========================================" -ForegroundColor Yellow
Write-Host "Found $($itemsToClean.Count) item(s) to clean" -ForegroundColor Yellow
Write-Host "========================================" -ForegroundColor Yellow
Write-Host ""

# List items
Write-Host "Items that will be removed:" -ForegroundColor Cyan
foreach ($item in $itemsToClean) {
    Write-Host "  - $($item.Name)" -ForegroundColor White
}

Write-Host ""
$confirm = Read-Host "Do you want to remove these items? (y/n)"

if ($confirm -ne "y") {
    Write-Host ""
    Write-Host "Cleanup canceled. No changes made." -ForegroundColor Yellow
    exit 0
}

Write-Host ""
Write-Host "Starting cleanup..." -ForegroundColor Yellow
Write-Host ""

$cleaned = 0
$failed = 0

# Clean each item
foreach ($item in $itemsToClean) {
    try {
        switch ($item.Type) {
            "Temp" {
                Write-Host "  Removing $($item.Name)..." -ForegroundColor Gray
                Remove-Item $item.Path -Force -ErrorAction Stop
                Write-Host "    [OK] Removed" -ForegroundColor Green
                $cleaned++
            }
            "Config" {
                if ($item.Path -eq ".env") {
                    Write-Host "  Removing $($item.Name)..." -ForegroundColor Gray
                    Remove-Item $item.Path -Force -ErrorAction Stop
                    Write-Host "    [OK] Removed" -ForegroundColor Green
                    $cleaned++
                } elseif ($item.Path -eq $claudeConfig) {
                    Write-Host "  Removing rs-waybill from Claude Desktop config..." -ForegroundColor Gray
                    $config = Get-Content $claudeConfig -Raw | ConvertFrom-Json
                    $config.mcpServers.PSObject.Properties.Remove("rs-waybill")
                    $config | ConvertTo-Json -Depth 10 | Out-File -FilePath $claudeConfig -Encoding UTF8 -Force
                    Write-Host "    [OK] Removed rs-waybill entry" -ForegroundColor Green
                    $cleaned++
                }
            }
            "Docker" {
                if ($item.Path -eq "docker-container") {
                    Write-Host "  Stopping and removing Docker container..." -ForegroundColor Gray
                    docker stop rs-waybill-mcp 2>$null | Out-Null
                    docker rm rs-waybill-mcp 2>$null | Out-Null
                    Write-Host "    [OK] Container removed" -ForegroundColor Green
                    $cleaned++
                } elseif ($item.Path -eq "docker-image") {
                    Write-Host "  Removing Docker image..." -ForegroundColor Gray
                    docker rmi $(docker images --filter "reference=mcpwaybill*" -q) 2>$null | Out-Null
                    Write-Host "    [OK] Image removed" -ForegroundColor Green
                    $cleaned++
                }
            }
            "Logs" {
                Write-Host "  Removing $($item.Name)..." -ForegroundColor Gray
                Remove-Item $item.Path -Recurse -Force -ErrorAction Stop
                Write-Host "    [OK] Removed" -ForegroundColor Green
                $cleaned++
            }
        }
    } catch {
        Write-Host "    [WARNING] Could not remove: $_" -ForegroundColor Yellow
        $failed++
    }
}

Write-Host ""
Write-Host "========================================" -ForegroundColor Green
Write-Host "Cleanup Complete!" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Green
Write-Host ""
Write-Host "Results:" -ForegroundColor Cyan
Write-Host "  Cleaned: $cleaned item(s)" -ForegroundColor Green
if ($failed -gt 0) {
    Write-Host "  Failed:  $failed item(s)" -ForegroundColor Yellow
}
Write-Host ""
Write-Host "Your system is now clean." -ForegroundColor White
Write-Host "You can run the installer again: powershell -ExecutionPolicy Bypass -File install.ps1" -ForegroundColor Gray
Write-Host ""

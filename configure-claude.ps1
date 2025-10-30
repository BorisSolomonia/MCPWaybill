#!/usr/bin/env pwsh
# Configure Claude Desktop for RS.ge Waybill MCP Server
# Run this script after manually installing Claude Desktop

$ErrorActionPreference = "Stop"

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  Claude Desktop Configuration Tool    " -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# Check if Claude Desktop is installed
$claudePath = "$env:LOCALAPPDATA\Programs\Claude\Claude.exe"
if (-not (Test-Path $claudePath)) {
    Write-Host "[ERROR] Claude Desktop is not installed" -ForegroundColor Red
    Write-Host ""
    Write-Host "Please install Claude Desktop first:" -ForegroundColor Yellow
    Write-Host "1. Visit: https://claude.ai/download" -ForegroundColor White
    Write-Host "2. Download and install Claude Desktop" -ForegroundColor White
    Write-Host "3. Run this script again" -ForegroundColor White
    Write-Host ""
    exit 1
}

Write-Host "[OK] Claude Desktop found at: $claudePath" -ForegroundColor Green
Write-Host ""

# Configure Claude Desktop
Write-Host "Configuring Claude Desktop..." -ForegroundColor Yellow

$claudeConfigPath = "$env:APPDATA\Claude\claude_desktop_config.json"
$claudeConfigDir = Split-Path -Parent $claudeConfigPath

# Create directory if it doesn't exist
if (-not (Test-Path $claudeConfigDir)) {
    New-Item -ItemType Directory -Path $claudeConfigDir -Force | Out-Null
}

# Create or update config
$config = @{
    mcpServers = @{
        "rs-waybill" = @{
            command = "docker"
            args = @(
                "exec",
                "-i",
                "rs-waybill-mcp",
                "node",
                "dist/index.js"
            )
        }
    }
}

# Check if config exists and merge
if (Test-Path $claudeConfigPath) {
    try {
        $existingConfig = Get-Content $claudeConfigPath -Raw | ConvertFrom-Json
        if ($existingConfig.mcpServers) {
            # Merge existing servers
            $existingConfig.mcpServers.PSObject.Properties | ForEach-Object {
                if ($_.Name -ne "rs-waybill") {
                    $config.mcpServers[$_.Name] = $_.Value
                }
            }
        }
        Write-Host "[INFO] Merged with existing Claude Desktop configuration" -ForegroundColor Gray
    } catch {
        Write-Host "[WARNING] Could not parse existing config. Creating new config." -ForegroundColor Yellow
    }
}

# Write config
$config | ConvertTo-Json -Depth 10 | Out-File -FilePath $claudeConfigPath -Encoding UTF8 -Force

Write-Host "[OK] Claude Desktop configured successfully" -ForegroundColor Green
Write-Host ""
Write-Host "Configuration saved to:" -ForegroundColor Gray
Write-Host "  $claudeConfigPath" -ForegroundColor Gray
Write-Host ""

# Check if Docker container is running
Write-Host "Checking Docker container status..." -ForegroundColor Yellow
try {
    $containerStatus = docker ps --filter "name=rs-waybill-mcp" --format "{{.Status}}" 2>$null

    if ($containerStatus -like "*Up*") {
        Write-Host "[OK] Docker container is running: $containerStatus" -ForegroundColor Green
    } else {
        Write-Host "[WARNING] Docker container is not running" -ForegroundColor Yellow
        Write-Host "Start the container with: docker-compose up -d" -ForegroundColor White
    }
} catch {
    Write-Host "[WARNING] Could not check Docker container status" -ForegroundColor Yellow
    Write-Host "Make sure Docker is running and the container is started" -ForegroundColor White
}

Write-Host ""
Write-Host "========================================" -ForegroundColor Green
Write-Host "Configuration Complete!" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Green
Write-Host ""
Write-Host "Next steps:" -ForegroundColor Cyan
Write-Host "1. Restart Claude Desktop (completely quit and reopen)" -ForegroundColor White
Write-Host "2. In Claude, ask: 'What tools do you have available?'" -ForegroundColor White
Write-Host "3. Try a query: 'Show me waybills from yesterday'" -ForegroundColor White
Write-Host ""

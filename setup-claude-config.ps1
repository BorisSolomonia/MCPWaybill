# Configure Claude Desktop for RS.ge Waybill MCP Server

$configDir = "$env:APPDATA\Claude"
if (-not (Test-Path $configDir)) {
    New-Item -ItemType Directory -Path $configDir -Force | Out-Null
    Write-Host "[OK] Created Claude config directory"
}

# Create config
$config = @{
    mcpServers = @{
        "rs-waybill" = @{
            command = "docker"
            args = @("exec", "-i", "rs-waybill-mcp", "node", "dist/index.js")
        }
    }
}

$configPath = Join-Path $configDir "claude_desktop_config.json"
$config | ConvertTo-Json -Depth 10 | Out-File -FilePath $configPath -Encoding UTF8 -Force

Write-Host "[OK] Claude Desktop configured successfully"
Write-Host "Config file: $configPath"
Write-Host ""
Write-Host "Next steps:"
Write-Host "  1. Restart Claude Desktop (completely quit and reopen)"
Write-Host "  2. Test by asking: 'Show me waybills from yesterday'"

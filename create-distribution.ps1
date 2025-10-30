#!/usr/bin/env pwsh
# Create distribution package for RS.ge Waybill MCP Server

$ErrorActionPreference = "Stop"

Write-Host "Creating distribution package..." -ForegroundColor Cyan
Write-Host ""

# 1. Build the project
Write-Host "[1/5] Building project..." -ForegroundColor Yellow
npm run build

# 2. Create distribution directory
Write-Host "[2/5] Creating distribution directory..." -ForegroundColor Yellow
$distDir = "distribution"
if (Test-Path $distDir) {
    Remove-Item -Recurse -Force $distDir
}
New-Item -ItemType Directory -Path $distDir | Out-Null

# 3. Copy necessary files
Write-Host "[3/5] Copying files..." -ForegroundColor Yellow

$filesToCopy = @(
    @{Source="dist"; Destination="$distDir/dist"; Type="Directory"},
    @{Source="config"; Destination="$distDir/config"; Type="Directory"},
    @{Source="docs"; Destination="$distDir/docs"; Type="Directory"},
    @{Source="Dockerfile"; Destination="$distDir/Dockerfile"; Type="File"},
    @{Source="docker-compose.yml"; Destination="$distDir/docker-compose.yml"; Type="File"},
    @{Source=".env.example"; Destination="$distDir/.env.example"; Type="File"},
    @{Source="package.json"; Destination="$distDir/package.json"; Type="File"},
    @{Source="package-lock.json"; Destination="$distDir/package-lock.json"; Type="File"},
    @{Source="README.md"; Destination="$distDir/README.md"; Type="File"},
    @{Source="install.ps1"; Destination="$distDir/install.ps1"; Type="File"},
    @{Source="install.sh"; Destination="$distDir/install.sh"; Type="File"},
    @{Source="configure-claude.ps1"; Destination="$distDir/configure-claude.ps1"; Type="File"},
    @{Source="cleanup.ps1"; Destination="$distDir/cleanup.ps1"; Type="File"},
    @{Source="INSTALL_GUIDE.md"; Destination="$distDir/INSTALL_GUIDE.md"; Type="File"},
    @{Source="CLEANUP_GUIDE.md"; Destination="$distDir/CLEANUP_GUIDE.md"; Type="File"}
)

foreach ($item in $filesToCopy) {
    if ($item.Type -eq "Directory") {
        if (Test-Path $item.Source) {
            Copy-Item -Path $item.Source -Destination $item.Destination -Recurse -Force
            Write-Host "  [OK] Copied $($item.Source)/" -ForegroundColor Green
        }
    } else {
        if (Test-Path $item.Source) {
            Copy-Item -Path $item.Source -Destination $item.Destination -Force
            Write-Host "  [OK] Copied $($item.Source)" -ForegroundColor Green
        }
    }
}

# 4. Create README for distribution
Write-Host "[4/5] Creating distribution README..." -ForegroundColor Yellow

$distReadme = @"
# RS.ge Waybill MCP Server - Distribution Package

## Quick Installation (2 Steps)

### Step 1: Extract this folder
Extract all files to your desired location (e.g., C:\MCPWaybill)

### Step 2: Run installer

**Windows:**
``````powershell
powershell -ExecutionPolicy Bypass -File install.ps1
``````

**Mac/Linux:**
``````bash
chmod +x install.sh
./install.sh
``````

## What Gets Installed

The installer will automatically:
1. Install Docker Desktop (if not present)
2. Install Claude Desktop (if not present)
3. Ask for your RS.ge credentials
4. Build and start the MCP server in Docker
5. Configure Claude Desktop to use the server

## After Installation

1. Restart Claude Desktop (completely quit and reopen)
2. Test in Claude: "Show me waybills from yesterday"

## Documentation

- **INSTALL_GUIDE.md** - Detailed installation instructions
- **README.md** - Project overview and usage
- **docs/** - Complete documentation

## Support

For issues or questions, see the troubleshooting section in INSTALL_GUIDE.md

---

**Package Version:** 2.0.0
**Build Date:** $(Get-Date -Format "yyyy-MM-dd")
"@

$distReadme | Out-File -FilePath "$distDir/README_FIRST.txt" -Encoding UTF8 -Force

# 5. Create ZIP file
Write-Host "[5/5] Creating ZIP archive..." -ForegroundColor Yellow

$zipName = "rs-waybill-mcp-distribution.zip"
if (Test-Path $zipName) {
    Remove-Item $zipName -Force
}

Compress-Archive -Path "$distDir/*" -DestinationPath $zipName -CompressionLevel Optimal

Write-Host ""
Write-Host "SUCCESS: Distribution package created successfully!" -ForegroundColor Green
Write-Host ""
Write-Host "Package: $zipName" -ForegroundColor Cyan
Write-Host ("Size: " + [math]::Round((Get-Item $zipName).Length / 1MB, 2) + " MB") -ForegroundColor Cyan
Write-Host ""
Write-Host "To distribute:" -ForegroundColor Yellow
Write-Host "1. Share the ZIP file with users" -ForegroundColor White
Write-Host "2. Users extract and run install.ps1 (Windows) or install.sh (Mac/Linux)" -ForegroundColor White
Write-Host "3. Done!" -ForegroundColor White
Write-Host ""

# Cleanup
Remove-Item -Recurse -Force $distDir

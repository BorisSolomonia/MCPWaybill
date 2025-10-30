#!/usr/bin/env pwsh
# RS.ge Waybill MCP Server - Automated Installation Script for Windows
# This script automatically installs Docker, Claude Desktop, and configures the MCP server

param(
    [Parameter(Mandatory=$false)]
    [string]$RSServiceUser,

    [Parameter(Mandatory=$false)]
    [string]$RSServicePassword
)

$ErrorActionPreference = "Stop"

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  RS.ge Waybill MCP Server Installer  " -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# Function to check if running as administrator
function Test-Administrator {
    $user = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($user)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

# Function to check virtualization
function Test-Virtualization {
    try {
        $systemInfo = systeminfo
        $vmLine = $systemInfo | Select-String -Pattern "Virtualization Enabled In Firmware"

        if ($vmLine -and $vmLine -match "Yes") {
            return $true
        }
        return $false
    } catch {
        # If check fails, assume it's available (don't block installation)
        return $true
    }
}

# Function to install Docker Desktop
function Install-Docker {
    Write-Host "[1/6] Checking Docker installation..." -ForegroundColor Yellow

    if (Get-Command docker -ErrorAction SilentlyContinue) {
        Write-Host "[OK] Docker is already installed" -ForegroundColor Green
        return
    }

    Write-Host "[INFO] Docker not found. Installing Docker Desktop..." -ForegroundColor Yellow

    # Check virtualization before installing Docker
    Write-Host "  Checking virtualization support..." -ForegroundColor Gray
    if (-not (Test-Virtualization)) {
        Write-Host ""
        Write-Host "[ERROR] Virtualization is not enabled" -ForegroundColor Red
        Write-Host ""
        Write-Host "Docker Desktop requires hardware virtualization to be enabled." -ForegroundColor Yellow
        Write-Host ""
        Write-Host "To enable virtualization:" -ForegroundColor Cyan
        Write-Host "  1. Restart your computer" -ForegroundColor White
        Write-Host "  2. Enter BIOS setup (press F2, F12, or Del during boot)" -ForegroundColor White
        Write-Host "  3. Find 'Virtualization Technology', 'Intel VT-x', or 'AMD-V'" -ForegroundColor White
        Write-Host "  4. Set it to 'Enabled'" -ForegroundColor White
        Write-Host "  5. Save changes and exit BIOS" -ForegroundColor White
        Write-Host "  6. Boot Windows and run this installer again" -ForegroundColor White
        Write-Host ""
        Write-Host "For detailed instructions, see: VIRTUALIZATION_GUIDE.md" -ForegroundColor Gray
        Write-Host ""

        $continue = Read-Host "Do you want to continue anyway? (y/n)"
        if ($continue -ne "y") {
            exit 1
        }
        Write-Host ""
        Write-Host "[WARNING] Continuing without virtualization check" -ForegroundColor Yellow
        Write-Host "  Docker installation may fail" -ForegroundColor Gray
    } else {
        Write-Host "  [OK] Virtualization is enabled" -ForegroundColor Green
    }
    Write-Host ""

    # Download Docker Desktop installer
    $dockerUrl = "https://desktop.docker.com/win/main/amd64/Docker%20Desktop%20Installer.exe"
    $dockerInstaller = "$env:TEMP\DockerDesktopInstaller.exe"

    Write-Host "  Downloading Docker Desktop..." -ForegroundColor Gray
    Invoke-WebRequest -Uri $dockerUrl -OutFile $dockerInstaller -UseBasicParsing

    Write-Host "  Installing Docker Desktop (this may take 5-10 minutes)..." -ForegroundColor Gray
    Write-Host "  Please wait, installation is in progress..." -ForegroundColor Gray

    # Start installation process
    $process = Start-Process -FilePath $dockerInstaller -ArgumentList "install --quiet" -PassThru

    # Wait with progress indicator
    $maxWaitSeconds = 600  # 10 minutes timeout
    $waited = 0
    $progressChars = @('|', '/', '-', '\')
    $progressIndex = 0

    while (-not $process.HasExited -and $waited -lt $maxWaitSeconds) {
        Start-Sleep -Milliseconds 500
        $waited += 0.5

        # Show progress spinner every second
        if ($waited % 1 -eq 0) {
            $minutes = [math]::Floor($waited / 60)
            $seconds = [math]::Floor($waited % 60)
            $timeStr = if ($minutes -gt 0) { "${minutes}m ${seconds}s" } else { "${seconds}s" }

            Write-Host "`r  Installing... $($progressChars[$progressIndex]) ($timeStr elapsed)" -NoNewline -ForegroundColor Gray
            $progressIndex = ($progressIndex + 1) % 4
        }
    }

    Write-Host "`r  Installing... Done!                    " -ForegroundColor Gray

    if (-not $process.HasExited) {
        Write-Host "[WARNING] Installation is taking longer than expected" -ForegroundColor Yellow
        Write-Host "  Waiting for installation to complete..." -ForegroundColor Gray
        $process.WaitForExit()
    }

    Write-Host "[OK] Docker Desktop installed successfully" -ForegroundColor Green
    Remove-Item $dockerInstaller -ErrorAction SilentlyContinue

    # Start Docker Desktop after installation
    Write-Host ""
    Write-Host "  Starting Docker Desktop for the first time..." -ForegroundColor Gray
    Write-Host "  This may take 2-3 minutes. Please wait..." -ForegroundColor Gray

    Start-Process "C:\Program Files\Docker\Docker\Docker Desktop.exe" -ErrorAction SilentlyContinue

    # Wait for Docker to be ready
    $dockerReady = $false
    $maxWaitDocker = 180  # 3 minutes
    $waitedDocker = 0
    $progressChars = @('|', '/', '-', '\')
    $progressIndex = 0

    while (-not $dockerReady -and $waitedDocker -lt $maxWaitDocker) {
        Start-Sleep -Milliseconds 500
        $waitedDocker += 0.5

        # Try to connect to Docker
        try {
            docker ps 2>$null | Out-Null
            $dockerReady = $true
            break
        } catch {
            # Docker not ready yet
        }

        # Show progress spinner every second
        if ($waitedDocker % 1 -eq 0) {
            $minutes = [math]::Floor($waitedDocker / 60)
            $seconds = [math]::Floor($waitedDocker % 60)
            $timeStr = if ($minutes -gt 0) { "${minutes}m ${seconds}s" } else { "${seconds}s" }

            Write-Host "`r  Starting Docker... $($progressChars[$progressIndex]) ($timeStr elapsed)" -NoNewline -ForegroundColor Gray
            $progressIndex = ($progressIndex + 1) % 4
        }
    }

    if ($dockerReady) {
        Write-Host "`r  Starting Docker... Done!                    " -ForegroundColor Gray
        Write-Host "[OK] Docker Desktop is ready" -ForegroundColor Green
    } else {
        Write-Host "`r  Starting Docker... Timeout                  " -ForegroundColor Gray
        Write-Host "[WARNING] Docker Desktop is taking longer than expected to start" -ForegroundColor Yellow
        Write-Host "  Please wait for Docker Desktop to fully start, then run this script again." -ForegroundColor White
        Write-Host "  You can check if Docker is ready by running: docker ps" -ForegroundColor Gray
        exit 1
    }
}

# Function to install Claude Desktop
function Install-ClaudeDesktop {
    Write-Host "[2/6] Checking Claude Desktop installation..." -ForegroundColor Yellow

    # Check multiple possible Claude Desktop installation locations
    $claudeInstalled = $false

    # Check new location: AnthropicClaude folder (current installations)
    $anthropicClaudeDir = "$env:LOCALAPPDATA\AnthropicClaude"
    if (Test-Path $anthropicClaudeDir) {
        $appDirs = Get-ChildItem -Path $anthropicClaudeDir -Directory -Filter "app-*" -ErrorAction SilentlyContinue
        if ($appDirs) {
            foreach ($appDir in $appDirs) {
                $claudeExe = Join-Path $appDir.FullName "claude.exe"
                if (Test-Path $claudeExe) {
                    $claudeInstalled = $true
                    break
                }
            }
        }
    }

    # Check old location: Programs\Claude folder (older installations)
    if (-not $claudeInstalled) {
        $oldClaudePath = "$env:LOCALAPPDATA\Programs\Claude\Claude.exe"
        if (Test-Path $oldClaudePath) {
            $claudeInstalled = $true
        }
    }

    # Check if Claude process is running
    if (-not $claudeInstalled) {
        $claudeProcess = Get-Process -Name "claude" -ErrorAction SilentlyContinue
        if ($claudeProcess) {
            $claudeInstalled = $true
        }
    }

    if ($claudeInstalled) {
        Write-Host "[OK] Claude Desktop is already installed" -ForegroundColor Green
        return $true
    }

    Write-Host "[INFO] Claude Desktop not found. Attempting to install..." -ForegroundColor Yellow

    # Download Claude Desktop installer with retry
    $claudeUrl = "https://storage.googleapis.com/osprey-downloads-c02f6a0d-347c-492b-a752-3e0651722e97/nest-win-x64/Claude-Setup-x64.exe"
    $claudeInstaller = "$env:TEMP\ClaudeSetup.exe"

    $maxRetries = 3
    $retryCount = 0
    $downloaded = $false

    while ($retryCount -lt $maxRetries -and -not $downloaded) {
        try {
            if ($retryCount -gt 0) {
                Write-Host "  Retry attempt $retryCount of $maxRetries..." -ForegroundColor Gray
            }

            Write-Host "  Downloading Claude Desktop..." -ForegroundColor Gray
            Invoke-WebRequest -Uri $claudeUrl -OutFile $claudeInstaller -UseBasicParsing -TimeoutSec 60
            $downloaded = $true
        } catch {
            $retryCount++
            if ($retryCount -lt $maxRetries) {
                Write-Host "  Download failed. Retrying in 3 seconds..." -ForegroundColor Yellow
                Start-Sleep -Seconds 3
            }
        }
    }

    if (-not $downloaded) {
        Write-Host "[WARNING] Could not download Claude Desktop automatically" -ForegroundColor Yellow
        Write-Host ""
        Write-Host "Please install Claude Desktop manually:" -ForegroundColor Cyan
        Write-Host "1. Visit: https://claude.ai/download" -ForegroundColor White
        Write-Host "2. Download and install Claude Desktop" -ForegroundColor White
        Write-Host "3. Run this script again" -ForegroundColor White
        Write-Host ""
        Write-Host "Or continue without Claude Desktop (you can install it later)" -ForegroundColor Cyan
        $continue = Read-Host "Continue without Claude Desktop? (y/n)"

        if ($continue -ne "y") {
            Write-Host "[INFO] Installation paused. Please install Claude Desktop and run this script again." -ForegroundColor Yellow
            exit 0
        }

        return $false
    }

    Write-Host "  Installing Claude Desktop (this may take 2-3 minutes)..." -ForegroundColor Gray
    Write-Host "  Please wait, installation is in progress..." -ForegroundColor Gray

    # Start installation process
    $process = Start-Process -FilePath $claudeInstaller -ArgumentList "/S" -PassThru

    # Wait with progress indicator
    $maxWaitSeconds = 180  # 3 minutes timeout
    $waited = 0
    $progressChars = @('|', '/', '-', '\')
    $progressIndex = 0

    while (-not $process.HasExited -and $waited -lt $maxWaitSeconds) {
        Start-Sleep -Milliseconds 500
        $waited += 0.5

        # Show progress spinner every second
        if ($waited % 1 -eq 0) {
            $minutes = [math]::Floor($waited / 60)
            $seconds = [math]::Floor($waited % 60)
            $timeStr = if ($minutes -gt 0) { "${minutes}m ${seconds}s" } else { "${seconds}s" }

            Write-Host "`r  Installing... $($progressChars[$progressIndex]) ($timeStr elapsed)" -NoNewline -ForegroundColor Gray
            $progressIndex = ($progressIndex + 1) % 4
        }
    }

    Write-Host "`r  Installing... Done!                    " -ForegroundColor Gray

    if (-not $process.HasExited) {
        Write-Host "[WARNING] Installation is taking longer than expected" -ForegroundColor Yellow
        Write-Host "  Waiting for installation to complete..." -ForegroundColor Gray
        $process.WaitForExit()
    }

    if ($process.ExitCode -eq 0 -or (Test-Path $claudePath)) {
        Write-Host "[OK] Claude Desktop installed successfully" -ForegroundColor Green
    } else {
        Write-Host "[WARNING] Installation may have failed (exit code: $($process.ExitCode))" -ForegroundColor Yellow
        Write-Host "  Please install Claude Desktop manually from: https://claude.ai/download" -ForegroundColor White
        return $false
    }

    Remove-Item $claudeInstaller -ErrorAction SilentlyContinue
    return $true
}

# Function to get RS.ge credentials
function Get-Credentials {
    Write-Host "[3/6] Configuring credentials..." -ForegroundColor Yellow

    if (-not $script:RSServiceUser) {
        Write-Host ""
        Write-Host "Enter RS.ge credentials:" -ForegroundColor Cyan
        $script:RSServiceUser = Read-Host "  Service User (format: TIN:UserID, e.g., 1234567890:0100701235)"
    }

    if (-not $script:RSServicePassword) {
        $securePassword = Read-Host "  Service Password" -AsSecureString
        $BSTR = [System.Runtime.InteropServices.Marshal]::SecureStringToBSTR($securePassword)
        $script:RSServicePassword = [System.Runtime.InteropServices.Marshal]::PtrToStringAuto($BSTR)
    }

    Write-Host "[OK] Credentials configured" -ForegroundColor Green
}

# Function to create .env file
function Create-EnvFile {
    Write-Host "[4/6] Creating configuration files..." -ForegroundColor Yellow

    $envContent = @"
RS_SERVICE_USER=$RSServiceUser
RS_SERVICE_PASSWORD=$RSServicePassword
LOG_LEVEL=info
NODE_ENV=production
"@

    $envContent | Out-File -FilePath ".env" -Encoding UTF8 -Force
    Write-Host "[OK] .env file created" -ForegroundColor Green
}

# Function to build and start Docker container
function Start-DockerContainer {
    Write-Host "[5/6] Building and starting Docker container..." -ForegroundColor Yellow

    # Check if Docker is running
    $dockerRunning = $false
    try {
        docker ps | Out-Null
        $dockerRunning = $true
    } catch {
        $dockerRunning = $false
    }

    if (-not $dockerRunning) {
        Write-Host "  Starting Docker Desktop..." -ForegroundColor Gray
        Start-Process "C:\Program Files\Docker\Docker\Docker Desktop.exe" -ErrorAction SilentlyContinue

        Write-Host "  Waiting for Docker to start (this may take 1-2 minutes)..." -ForegroundColor Gray
        $maxWait = 120
        $waited = 0
        $progressChars = @('|', '/', '-', '\')
        $progressIndex = 0

        while ($waited -lt $maxWait) {
            Start-Sleep -Milliseconds 500
            $waited += 0.5

            try {
                docker ps 2>$null | Out-Null
                $dockerRunning = $true
                break
            } catch {
                # Docker not ready yet
            }

            # Show progress spinner every second
            if ($waited % 1 -eq 0) {
                $seconds = [math]::Floor($waited)
                Write-Host "`r  Waiting for Docker... $($progressChars[$progressIndex]) ($seconds seconds)" -NoNewline -ForegroundColor Gray
                $progressIndex = ($progressIndex + 1) % 4
            }
        }

        if (-not $dockerRunning) {
            Write-Host "`r  Waiting for Docker... Timeout              " -ForegroundColor Gray
            Write-Host ""
            Write-Host "[ERROR] Docker failed to start within 2 minutes." -ForegroundColor Red
            Write-Host ""
            Write-Host "Possible reasons:" -ForegroundColor Yellow
            Write-Host "  1. Docker Desktop needs more time to start (be patient)" -ForegroundColor White
            Write-Host "  2. Virtualization is not enabled in BIOS" -ForegroundColor White
            Write-Host "  3. Hyper-V is not enabled in Windows" -ForegroundColor White
            Write-Host ""
            Write-Host "What to do:" -ForegroundColor Cyan
            Write-Host "  1. Check if Docker Desktop is starting (look for whale icon in system tray)" -ForegroundColor White
            Write-Host "  2. Wait for Docker to fully start (may take 3-5 minutes on first run)" -ForegroundColor White
            Write-Host "  3. Once Docker is ready, run this script again" -ForegroundColor White
            Write-Host ""
            Write-Host "Or enable virtualization:" -ForegroundColor Cyan
            Write-Host "  1. Restart computer and enter BIOS (press F2/F12/Del during boot)" -ForegroundColor White
            Write-Host "  2. Enable 'Virtualization Technology' or 'Intel VT-x' or 'AMD-V'" -ForegroundColor White
            Write-Host "  3. Save and restart, then run this script again" -ForegroundColor White
            Write-Host ""
            exit 1
        }

        Write-Host "`r  Waiting for Docker... Ready!                    " -ForegroundColor Gray
        Write-Host "[OK] Docker Desktop is ready" -ForegroundColor Green
    }

    Write-Host "  Building Docker image..." -ForegroundColor Gray
    docker-compose build --quiet

    Write-Host "  Starting container..." -ForegroundColor Gray
    docker-compose up -d

    Write-Host "[OK] Docker container is running" -ForegroundColor Green
}

# Function to configure Claude Desktop
function Configure-ClaudeDesktop {
    Write-Host "[6/6] Configuring Claude Desktop..." -ForegroundColor Yellow

    $claudeConfigPath = "$env:APPDATA\Claude\claude_desktop_config.json"
    $claudeConfigDir = Split-Path -Parent $claudeConfigPath

    # Create directory if it doesn't exist
    if (-not (Test-Path $claudeConfigDir)) {
        New-Item -ItemType Directory -Path $claudeConfigDir -Force | Out-Null
    }

    # Get current directory
    $currentDir = (Get-Location).Path.Replace('\', '\\')

    # Create clean JSON config (not using ConvertTo-Json to avoid formatting issues)
    $jsonConfig = @"
{
  "mcpServers": {
    "rs-waybill": {
      "command": "docker",
      "args": ["exec", "-i", "rs-waybill-mcp", "node", "dist/index.js"]
    }
  }
}
"@

    # Check if config exists and merge
    if (Test-Path $claudeConfigPath) {
        try {
            $existingConfig = Get-Content $claudeConfigPath -Raw | ConvertFrom-Json
            if ($existingConfig.mcpServers) {
                # Convert existing config to hashtable for merging
                $mergedServers = @{}
                $existingConfig.mcpServers.PSObject.Properties | ForEach-Object {
                    if ($_.Name -ne "rs-waybill") {
                        $mergedServers[$_.Name] = $_.Value
                    }
                }

                # Add rs-waybill server
                $mergedServers["rs-waybill"] = @{
                    command = "docker"
                    args = @("exec", "-i", "rs-waybill-mcp", "node", "dist/index.js")
                }

                # Create merged config with clean JSON
                $jsonConfig = @"
{
  "mcpServers": {
"@
                $serverEntries = @()
                foreach ($serverName in $mergedServers.Keys) {
                    $server = $mergedServers[$serverName]
                    $cmd = $server.command
                    $argsJson = ($server.args | ConvertTo-Json -Compress)
                    $serverEntries += @"
    "$serverName": {
      "command": "$cmd",
      "args": $argsJson
    }
"@
                }
                $jsonConfig += "`n" + ($serverEntries -join ",`n") + @"

  }
}
"@
            }
        } catch {
            # If existing config is invalid, just overwrite with new config
            Write-Host "  [WARNING] Existing config was invalid, creating fresh config" -ForegroundColor Yellow
        }
    }

    # Write clean JSON config
    $jsonConfig | Out-File -FilePath $claudeConfigPath -Encoding UTF8 -Force -NoNewline

    Write-Host "[OK] Claude Desktop configured" -ForegroundColor Green
}

# Function to test installation
function Test-Installation {
    Write-Host ""
    Write-Host "========================================" -ForegroundColor Cyan
    Write-Host "Testing Installation" -ForegroundColor Cyan
    Write-Host "========================================" -ForegroundColor Cyan
    Write-Host ""

    Write-Host "Checking Docker container status..." -ForegroundColor Yellow
    $containerStatus = docker ps --filter "name=rs-waybill-mcp" --format "{{.Status}}"

    if ($containerStatus -like "*Up*") {
        Write-Host "[OK] Container is running: $containerStatus" -ForegroundColor Green
    } else {
        Write-Host "[ERROR] Container is not running properly" -ForegroundColor Red
        docker logs rs-waybill-mcp --tail 20
    }
}

# Main installation flow
function Main {
    Write-Host "Starting installation process..." -ForegroundColor Cyan
    Write-Host ""

    # Check administrator rights
    if (-not (Test-Administrator)) {
        Write-Host "[WARNING] Not running as Administrator" -ForegroundColor Yellow
        Write-Host "  Some installations may require administrator rights." -ForegroundColor Yellow
        Write-Host "  If installation fails, please run PowerShell as Administrator and try again." -ForegroundColor Yellow
        Write-Host ""
        $continue = Read-Host "Continue anyway? (y/n)"
        if ($continue -ne "y") {
            exit 0
        }
    }

    try {
        Install-Docker
        $claudeInstalled = Install-ClaudeDesktop
        Get-Credentials
        Create-EnvFile
        Start-DockerContainer

        if ($claudeInstalled) {
            Configure-ClaudeDesktop
        } else {
            Write-Host ""
            Write-Host "[INFO] Skipping Claude Desktop configuration (not installed)" -ForegroundColor Yellow
            Write-Host "After installing Claude Desktop manually, run this command to configure:" -ForegroundColor Cyan
            Write-Host "  powershell -ExecutionPolicy Bypass -File configure-claude.ps1" -ForegroundColor White
            Write-Host ""
        }

        Test-Installation

        Write-Host ""
        Write-Host "========================================" -ForegroundColor Green
        Write-Host "Installation Complete!" -ForegroundColor Green
        Write-Host "========================================" -ForegroundColor Green
        Write-Host ""

        if ($claudeInstalled) {
            Write-Host "Next steps:" -ForegroundColor Cyan
            Write-Host "1. Restart Claude Desktop (completely quit and reopen)" -ForegroundColor White
            Write-Host "2. In Claude, ask: 'What tools do you have available?'" -ForegroundColor White
            Write-Host "3. Try a query: 'Show me waybills from yesterday'" -ForegroundColor White
        } else {
            Write-Host "Next steps:" -ForegroundColor Cyan
            Write-Host "1. Install Claude Desktop from: https://claude.ai/download" -ForegroundColor White
            Write-Host "2. After installation, configure it by running:" -ForegroundColor White
            Write-Host "   powershell -ExecutionPolicy Bypass -File configure-claude.ps1" -ForegroundColor Gray
            Write-Host "3. Restart Claude Desktop (completely quit and reopen)" -ForegroundColor White
            Write-Host "4. In Claude, ask: 'What tools do you have available?'" -ForegroundColor White
        }

        Write-Host ""
        Write-Host "Useful commands:" -ForegroundColor Cyan
        Write-Host "  View logs:        docker logs rs-waybill-mcp -f" -ForegroundColor Gray
        Write-Host "  Stop server:      docker-compose down" -ForegroundColor Gray
        Write-Host "  Start server:     docker-compose up -d" -ForegroundColor Gray
        Write-Host "  Restart server:   docker-compose restart" -ForegroundColor Gray
        Write-Host ""

    } catch {
        Write-Host ""
        Write-Host "[ERROR] Installation failed: $_" -ForegroundColor Red
        Write-Host ""
        Write-Host "Please check the error message above and try again." -ForegroundColor Yellow
        Write-Host "For help, see: docs/SETUP_AND_DEPLOYMENT.md" -ForegroundColor Yellow
        exit 1
    }
}

# Run main installation
Main

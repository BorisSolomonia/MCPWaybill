# RS.ge Waybill MCP Server - 2-Step Installation Guide

## Overview

This guide provides a **simple 2-step installation** that automatically handles all prerequisites including Docker and Claude Desktop.

---

## Prerequisites

Only one requirement: **An internet connection**

Everything else (Docker, Claude Desktop, dependencies) will be installed automatically.

---

## Installation Steps

### Step 1: Download

Download the installation package to the target computer:

**Option A: Download ZIP**
- Download `rs-waybill-mcp.zip` from your distribution source
- Extract to desired location (e.g., `C:\MCPWaybill` or `~/MCPWaybill`)

**Option B: Clone from Git**
```bash
git clone <repository-url> MCPWaybill
cd MCPWaybill
```

---

### Step 2: Run Installation Script

Navigate to the extracted folder and run the automated installer:

#### Windows:

```powershell
# Open PowerShell in the project folder
# Right-click on install.ps1 → Run with PowerShell
# OR run manually:

powershell -ExecutionPolicy Bypass -File install.ps1
```

**With credentials as parameters:**
```powershell
powershell -ExecutionPolicy Bypass -File install.ps1 -RSServiceUser "1234567890:0100701235" -RSServicePassword "YourPassword"
```

#### Mac/Linux:

```bash
# Navigate to project folder
cd MCPWaybill

# Make script executable
chmod +x install.sh

# Run installer
./install.sh
```

**With credentials as parameters:**
```bash
./install.sh
# Enter credentials when prompted
```

---

## What the Installer Does

The automated installer performs these steps:

1. ✅ **Checks and installs Docker Desktop** (if not installed)
2. ✅ **Checks and installs Claude Desktop** (if not installed)
3. ✅ **Prompts for RS.ge credentials** (or uses parameters)
4. ✅ **Creates configuration files** (.env)
5. ✅ **Builds and starts Docker container**
6. ✅ **Configures Claude Desktop** to use the MCP server
7. ✅ **Tests the installation**

Total time: **5-10 minutes** (depending on internet speed)

---

## After Installation

### 3. Test the Installation

1. **Restart Claude Desktop** (completely quit and reopen)

2. **Verify tools are available:**
   ```
   What tools do you have available?
   ```

   Claude should list RS.ge waybill tools.

3. **Run a test query:**
   ```
   Show me waybills from yesterday
   ```

   OR

   ```
   Show me waybills from 2025-10-19 to 2025-10-21
   ```

---

## Advantages of Docker Approach

### Why Docker is Better:

✅ **Isolated Environment**
- No conflicts with other Node.js projects
- Consistent behavior across all computers
- Easy to remove completely

✅ **Simplified Installation**
- No need to install Node.js manually
- All dependencies bundled in container
- Works the same on Windows, Mac, Linux

✅ **Easy Management**
- Start/stop with one command
- View logs easily
- Update by rebuilding container

✅ **Security**
- Credentials isolated in container
- Container runs with limited permissions
- Easy to backup and restore

✅ **Portability**
- Move to another computer: just copy the folder
- Same Docker image works everywhere
- No "works on my machine" problems

---

## Common Management Commands

```bash
# View real-time logs
docker logs rs-waybill-mcp -f

# Stop the server
docker-compose down

# Start the server
docker-compose up -d

# Restart the server
docker-compose restart

# Rebuild after code changes
docker-compose build --no-cache
docker-compose up -d

# Check container status
docker ps

# View container resource usage
docker stats rs-waybill-mcp
```

---

## Updating Credentials

If you need to change RS.ge credentials:

1. **Edit .env file:**
   ```bash
   notepad .env  # Windows
   nano .env     # Mac/Linux
   ```

2. **Update credentials:**
   ```bash
   RS_SERVICE_USER=NewTIN:NewUserID
   RS_SERVICE_PASSWORD=NewPassword
   ```

3. **Restart container:**
   ```bash
   docker-compose restart
   ```

---

## Troubleshooting

### Installation Script Fails

**Windows: "Execution Policy" error**
```powershell
# Run PowerShell as Administrator, then:
Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser

# Run installer again
.\install.ps1
```

**Mac: "Permission denied"**
```bash
chmod +x install.sh
./install.sh
```

### Docker Not Starting

**Windows:**
1. Check if Virtualization is enabled in BIOS
2. Enable Hyper-V in Windows Features
3. Restart computer
4. Run installer again

**Mac:**
1. Check System Preferences → Security & Privacy
2. Allow Docker to run
3. Restart Docker Desktop

**Linux:**
```bash
# Check Docker service
sudo systemctl status docker

# Start Docker
sudo systemctl start docker

# Enable Docker on boot
sudo systemctl enable docker
```

### Container Not Running

```bash
# Check container logs for errors
docker logs rs-waybill-mcp

# Check container status
docker ps -a

# Restart container
docker-compose restart

# Rebuild container
docker-compose down
docker-compose up -d --build
```

### Claude Desktop Not Seeing Tools

1. **Check config file location:**
   - Windows: `%APPDATA%\Claude\claude_desktop_config.json`
   - Mac: `~/Library/Application Support/Claude/claude_desktop_config.json`
   - Linux: `~/.config/Claude/claude_desktop_config.json`

2. **Verify config content:**
   ```json
   {
     "mcpServers": {
       "rs-waybill": {
         "command": "docker",
         "args": [
           "exec",
           "-i",
           "rs-waybill-mcp",
           "node",
           "dist/index.js"
         ]
       }
     }
   }
   ```

3. **Restart Claude Desktop** (completely quit, not just close)

4. **Check Docker container is running:**
   ```bash
   docker ps
   ```

---

## Uninstalling

To completely remove the installation:

```bash
# Stop and remove container
docker-compose down

# Remove Docker image
docker rmi mcpwaybill-rs-waybill-mcp

# Remove project folder
rm -rf C:\MCPWaybill  # Windows
rm -rf ~/MCPWaybill   # Mac/Linux

# Remove Claude Desktop config (optional)
# Edit %APPDATA%\Claude\claude_desktop_config.json
# Remove the "rs-waybill" section
```

---

## For Developers: Building Distribution Package

To create a distribution package for others to install:

```bash
# 1. Build the project
npm run build

# 2. Create distribution package
.\create-distribution.ps1  # Windows
./create-distribution.sh   # Mac/Linux

# This creates: rs-waybill-mcp-distribution.zip
# Contains:
# - Dockerfile
# - docker-compose.yml
# - dist/ (compiled code)
# - config/ (configuration files)
# - install.ps1 (Windows installer)
# - install.sh (Mac/Linux installer)
# - INSTALL_GUIDE.md (this file)
# - README.md
```

Share the ZIP file with users, and they only need to:
1. Extract ZIP
2. Run install script

---

## Security Notes

✅ **Credentials are secured:**
- Stored in `.env` file (git-ignored)
- Never committed to version control
- Only accessible within Docker container

✅ **Container isolation:**
- Container runs with limited permissions
- No direct access to host system
- Network traffic only for RS.ge API

✅ **Best practices:**
- Use different credentials for dev/test/production
- Regularly update Docker and Claude Desktop
- Keep credentials confidential
- Use strong passwords

---

## Support

### Documentation:
- `README.md` - Project overview
- `docs/SETUP_AND_DEPLOYMENT.md` - Detailed setup
- `docs/PROJECT_DOCUMENTATION.md` - Technical details
- `docs/RS_GE_API_BEST_PRACTICES.md` - API usage tips

### Getting Help:
1. Check logs: `docker logs rs-waybill-mcp -f`
2. Review troubleshooting section above
3. Check Docker status: `docker ps`
4. Verify credentials in `.env` file

---

## Comparison: Traditional vs Docker Installation

| Aspect | Traditional | Docker (This Method) |
|--------|-------------|---------------------|
| **Prerequisites** | Node.js 18+, npm, Claude Desktop | Just Docker (auto-installed) |
| **Installation Time** | 15-30 minutes | 5-10 minutes (automated) |
| **Steps** | 9 manual steps | 2 steps (download + run) |
| **Node.js Version** | Must manage manually | Bundled in container |
| **Dependencies** | Install via npm | Pre-packaged |
| **Portability** | OS-specific setup | Works everywhere |
| **Updates** | npm update + rebuild | Rebuild container |
| **Isolation** | Shares Node.js environment | Completely isolated |
| **Cleanup** | Manual removal | One command |

---

## Conclusion

The Docker-based installation provides:
- ✅ Faster setup (2 steps instead of 9)
- ✅ Automatic prerequisite installation
- ✅ Better isolation and security
- ✅ Easier management and updates
- ✅ Consistent behavior across all systems

**Total effort for end user:**
1. Download and extract
2. Run one script
3. Enter credentials
4. Done!

---

**Version:** 2.0.0
**Last Updated:** 2025-01-XX
**Tested On:** Windows 10/11, macOS Ventura+, Ubuntu 22.04+

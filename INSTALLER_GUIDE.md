# Windows Installer Guide - RS.ge Waybill MCP Server

## Overview

The RS.ge Waybill MCP Server now has a **professional Windows installer** (`.exe`) that provides a seamless one-click installation experience.

**No more ZIP files!** Just download the installer, run it, and you're done.

---

## For End Users: How to Install

### Simple 2-Step Installation

#### Step 1: Download the Installer

Download: **RS-Waybill-MCP-Setup.exe** (1.98 MB)

#### Step 2: Run the Installer

Double-click `RS-Waybill-MCP-Setup.exe` and follow the wizard.

### Installation Wizard Steps

**1. Welcome Screen**
```
RS.ge Waybill MCP Server Setup
  Welcome to the installation wizard

  This will install RS.ge Waybill MCP Server version 2.4 on your computer.

  [Next >]
```

**2. Prerequisites Information**
```
Prerequisites Check
  The installer will check and install required software

  This installer requires the following software:
    • Docker Desktop (for running the MCP server)
    • Claude Desktop (for using the MCP server)

  The installer will automatically check if these are installed.
  If not, you can choose to install them automatically.

  [< Back]  [Next >]
```

**3. Enter RS.ge Credentials**
```
RS.ge Credentials
  Enter your RS.ge API credentials

  Username (TIN): [__________]
  Password:       [**********]

  These credentials will be used to connect to the RS.ge Waybill API.

  [< Back]  [Next >]
```

**4. Choose Installation Directory**
```
Select Destination Location
  Where should RS.ge Waybill MCP Server be installed?

  Install to:
  C:\Program Files\RSWaybillMCP  [Browse...]

  [< Back]  [Next >]
```

**5. Confirm Installation**
```
Ready to Install
  Setup is now ready to begin installing on your computer.

  Click Install to continue, or click Back to review or change settings.

  [< Back]  [Install]
```

**6. Installation Progress**
```
Installing
  Please wait while Setup installs RS.ge Waybill MCP Server...

  [████████████████████░░░░] 75%

  Current file: install.ps1
```

**7. Run Automatic Setup**
```
Do you want to run the automatic installation now?

This will:
  • Check and install Docker Desktop (if needed)
  • Check and install Claude Desktop (if needed)
  • Build and start the MCP server
  • Configure Claude Desktop

This may take 5-15 minutes depending on your system.

[Yes]  [No]
```

If you click **Yes**, a PowerShell window opens showing progress:
```powershell
[1/6] Checking Docker installation...
[OK] Docker Desktop is already installed

[2/6] Checking Claude Desktop installation...
[OK] Claude Desktop is already installed

[3/6] Configuring credentials...
[OK] Credentials saved

[4/6] Creating configuration files...
[OK] .env file created

[5/6] Building and starting Docker container...
  Building Docker image...
  Starting container...
[OK] Docker container is running

[6/6] Configuring Claude Desktop...
[OK] Claude Desktop configured

========================================
Installation Complete!
========================================
```

**8. Completion**
```
Completing the RS.ge Waybill MCP Server Setup Wizard
  Setup has finished installing on your computer.

  After installation is complete:
    1. Restart Claude Desktop
    2. Test by asking: "Show me waybills from yesterday"

  [✓] View README

  [Finish]
```

---

## What Gets Installed

### Files Installed

All files are installed to: `C:\Program Files\RSWaybillMCP\`

```
C:\Program Files\RSWaybillMCP\
├── dist\                    # Compiled application
├── config\                  # Configuration files
├── docs\                    # Documentation
├── logs\                    # Application logs
├── Dockerfile               # Docker container definition
├── docker-compose.yml       # Docker orchestration
├── .env                     # Your credentials (encrypted)
├── package.json             # Node.js dependencies
├── install.ps1              # Installation script
├── configure-claude.ps1     # Claude configuration script
├── cleanup.ps1              # Cleanup script
└── README.md                # Documentation
```

### Start Menu Shortcuts

The installer creates shortcuts in the Start Menu:

```
Start Menu > RS.ge Waybill MCP Server
  ├── Configure RS Waybill MCP
  ├── Cleanup Installation
  ├── Installation Folder
  ├── Documentation
  └── Uninstall RS.ge Waybill MCP Server
```

### System Changes

- **Docker Desktop**: Installed if not present (automatic)
- **Claude Desktop**: Installed if not present (automatic)
- **Docker Container**: `rs-waybill-mcp` container created
- **Claude Config**: `%APPDATA%\Claude\claude_desktop_config.json` updated

---

## After Installation

### 1. Restart Claude Desktop

**Important:** You must restart Claude Desktop for changes to take effect.

1. Completely quit Claude Desktop (right-click system tray icon → Quit)
2. Wait 5 seconds
3. Reopen Claude Desktop

### 2. Test the Installation

Open Claude Desktop and try:

```
"Show me waybills from yesterday"
```

or

```
"List all waybills for TIN 12345678901"
```

If it works, you'll see waybill data!

### 3. Verify Installation

Check that the Docker container is running:

```powershell
docker ps
```

You should see:
```
CONTAINER ID   IMAGE                    STATUS
abc123def456   mcpwaybill-rs-waybill-mcp   Up 2 minutes
```

---

## Uninstalling

### Option 1: Windows Control Panel (Recommended)

1. Open **Control Panel**
2. Go to **Programs > Programs and Features**
3. Find **RS.ge Waybill MCP Server**
4. Click **Uninstall**
5. Follow the uninstall wizard

The uninstaller will:
- Stop and remove Docker containers
- Remove all installed files
- Clean up Claude Desktop configuration
- Remove Start Menu shortcuts

### Option 2: Start Menu

1. Open Start Menu
2. Find **RS.ge Waybill MCP Server**
3. Click **Uninstall RS.ge Waybill MCP Server**

---

## Troubleshooting

### Issue: "This app can't run on your PC"

**Cause:** Installer requires Windows 10/11 64-bit

**Solution:**
- Verify you're running Windows 10 or 11 (64-bit)
- Right-click installer → Properties → Unblock

### Issue: "Windows protected your PC" (SmartScreen)

**Cause:** Installer is not digitally signed

**Solution:**
1. Click **More info**
2. Click **Run anyway**

This is normal for installers without a code signing certificate.

### Issue: Installation Hangs During Docker Setup

**Cause:** Docker Desktop is taking longer to start

**Solution:**
1. Wait 5-10 minutes (Docker first-time startup is slow)
2. Check Docker Desktop is starting (whale icon in system tray)
3. If it fails, restart computer and run installer again

### Issue: "Docker Desktop installation failed"

**Cause:** Virtualization not enabled in BIOS

**Solution:**
1. Restart computer
2. Enter BIOS (press F2/F12/Del during boot)
3. Enable **Intel VT-x** or **AMD-V**
4. Save and restart
5. Run installer again

### Issue: Claude Desktop Doesn't Detect MCP Server

**Cause:** Claude Desktop not restarted after installation

**Solution:**
1. Completely quit Claude Desktop (system tray → Quit)
2. Wait 10 seconds
3. Reopen Claude Desktop
4. Try asking for waybills again

### Issue: Manual Installation Needed

If automatic installation fails, you can run it manually:

```powershell
cd "C:\Program Files\RSWaybillMCP"
powershell -ExecutionPolicy Bypass -File install.ps1
```

---

## For Developers: Building the Installer

### Prerequisites

**Install Inno Setup 6**

Download and install from: https://jrsoftware.org/isdl.php

Or run:
```powershell
powershell -ExecutionPolicy Bypass -File install-inno-setup.ps1
```

### Build the Installer

```bash
npm run installer
```

This will:
1. Build the TypeScript project
2. Compile the Inno Setup script
3. Create `installer-output/RS-Waybill-MCP-Setup.exe`

### Customize the Installer

Edit `installer.iss` to customize:

```pascal
; Change app name
#define MyAppName "Your App Name"

; Change version
#define MyAppVersion "2.5"

; Change publisher
#define MyAppPublisher "Your Company"

; Change default installation directory
DefaultDirName={autopf}\YourAppFolder
```

### Test the Installer

```powershell
.\installer-output\RS-Waybill-MCP-Setup.exe
```

**Important:** Test in a clean VM or test machine to verify:
- Fresh installation works
- Docker installation works
- Claude Desktop detection works
- Uninstallation works

---

## Installer Features

### ✅ Professional UI
- Modern wizard-style interface
- Step-by-step guidance
- Progress indicators
- Helpful messages

### ✅ Credential Input
- Secure password input (masked)
- Validation (ensures fields not empty)
- Saved to `.env` file automatically

### ✅ Automatic Prerequisites
- Detects if Docker installed
- Detects if Claude Desktop installed
- Installs missing prerequisites automatically
- Shows progress during installation

### ✅ Silent Installation Support
- Can run with `/SILENT` flag for automated deployments
- Can run with `/VERYSILENT` flag for completely silent installation
- Can pass credentials via command line

### ✅ Proper Uninstaller
- Appears in Windows Control Panel
- Removes all files and configurations
- Cleans up Docker containers
- Removes Claude Desktop configuration

### ✅ Start Menu Integration
- Creates shortcuts for common tasks
- Easy access to configuration
- Quick access to documentation

---

## Advanced: Silent Installation

For IT administrators deploying to multiple machines:

```powershell
# Silent installation with default settings
RS-Waybill-MCP-Setup.exe /SILENT /DIR="C:\RSWaybill"

# Very silent (no UI at all)
RS-Waybill-MCP-Setup.exe /VERYSILENT /NORESTART

# With custom installation directory
RS-Waybill-MCP-Setup.exe /SILENT /DIR="D:\Applications\RSWaybill"
```

**Note:** Credentials must be configured manually after silent installation.

---

## Version History

### Version 2.4 (Current)
- ✅ Professional Windows installer (.exe)
- ✅ Wizard-style UI with credential input
- ✅ Automatic Docker and Claude Desktop installation
- ✅ Proper uninstaller
- ✅ Start Menu shortcuts

### Version 2.3
- Auto-start Docker after installation
- Progress indicators for Docker startup

### Version 2.0-2.2
- ZIP-based distribution
- Manual extraction required

---

## Comparison: Installer vs ZIP

| Feature | ZIP Distribution | Installer (.exe) |
|---------|------------------|------------------|
| **User Experience** | Extract files manually | Double-click installer |
| **Credentials** | Edit .env file manually | GUI dialog in installer |
| **Prerequisites** | Run install.ps1 manually | Automatic detection & install |
| **Uninstallation** | Delete files manually | Windows Control Panel |
| **Start Menu** | No shortcuts | Automatic shortcuts created |
| **Professional** | No | Yes |
| **User Confusion** | High | Low |
| **Distribution** | ZIP file | Single .exe file |

---

## Summary

✅ **One-click installation** - Just run the .exe file
✅ **Professional wizard UI** - Step-by-step guidance
✅ **Credential input** - No manual .env editing
✅ **Automatic prerequisites** - Installs Docker & Claude
✅ **Proper uninstaller** - Clean removal
✅ **Start Menu shortcuts** - Easy access to tools
✅ **Better user experience** - Less confusion, fewer support tickets

**The installer makes deployment incredibly simple!** 🚀

---

**Version:** 2.4
**Installer Size:** 1.98 MB
**Status:** ✅ Ready for distribution
**Build Command:** `npm run installer`

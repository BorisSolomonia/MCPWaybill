# Cleanup Guide - Interrupted Installation

## Do You Need to Clean Up?

**Short Answer:** It's **optional** but recommended for a clean slate.

**Why?** The interrupted installation may have created:
- Temporary installer files (safe to remove)
- Partial configuration files (should be removed)
- Docker containers/images (should be removed if incomplete)

---

## What Gets Created During Installation?

### 1. **Temporary Files** (Always safe to remove)

| File | Location | Size | Safe to Remove? |
|------|----------|------|-----------------|
| Docker installer | `%TEMP%\DockerDesktopInstaller.exe` | ~500 MB | ✅ Yes |
| Claude installer | `%TEMP%\ClaudeSetup.exe` | ~200 MB | ✅ Yes |

**Impact if not removed:** Wastes disk space

---

### 2. **Configuration Files**

| File | Location | Contains | Safe to Remove? |
|------|----------|----------|-----------------|
| `.env` | Installation directory | Your RS.ge credentials | ⚠️ Yes (but contains passwords) |

**Impact if not removed:**
- Old credentials remain
- Re-running installer may use old credentials
- **Security risk** if credentials are wrong/old

---

### 3. **Docker Containers and Images**

| Item | Name | Size | Safe to Remove? |
|------|------|------|-----------------|
| Container | `rs-waybill-mcp` | ~50 MB | ✅ Yes |
| Image | `mcpwaybill-rs-waybill-mcp` | ~150 MB | ✅ Yes |

**Impact if not removed:**
- Incomplete container may not work
- Wastes disk space
- May cause conflicts with new installation

---

### 4. **Claude Desktop Configuration**

| File | Location | Contains | Safe to Remove? |
|------|----------|----------|-----------------|
| `claude_desktop_config.json` | `%APPDATA%\Claude\` | MCP server config | ⚠️ Partial (remove only rs-waybill entry) |

**Impact if not removed:**
- Claude Desktop may try to connect to non-existent server
- May show errors in Claude Desktop logs

---

### 5. **Installed Applications**

| Application | Location | Safe to Remove? |
|-------------|----------|-----------------|
| Docker Desktop | Program Files | ❌ No (unless you don't want it) |
| Claude Desktop | `%LOCALAPPDATA%\Programs\Claude` | ❌ No (unless you don't want it) |

**Note:** These are complete applications and should only be removed if you don't want them at all.

---

## Easy Cleanup: Run the Cleanup Script

We've created an automated cleanup script for you:

```powershell
powershell -ExecutionPolicy Bypass -File cleanup.ps1
```

### What the Script Does

1. **Scans** for files created during installation
2. **Shows** what it found
3. **Asks** for confirmation before removing
4. **Removes** only the items you approve
5. **Reports** what was cleaned

### Example Output

```powershell
C:\Users\Admin\Downloads\rs-waybill-mcp-distribution>powershell -ExecutionPolicy Bypass -File cleanup.ps1

========================================
  Installation Cleanup Tool
========================================

[1/5] Checking for temporary installer files...
  Found: Claude installer in temp folder

[2/5] Checking for configuration files...
  Found: .env file (contains credentials)

[3/5] Checking for Docker containers...
  Found: Docker container 'rs-waybill-mcp'
  Found: Docker image for MCP server

[4/5] Checking for Claude Desktop configuration...
  Found: rs-waybill configuration in Claude Desktop

[5/5] Checking for log files...
  No log files found

========================================
Found 4 item(s) to clean
========================================

Items that will be removed:
  - Claude installer
  - .env configuration file
  - Docker container (rs-waybill-mcp)
  - Docker image
  - Claude Desktop config (rs-waybill entry)

Do you want to remove these items? (y/n): y

Starting cleanup...

  Removing Claude installer...
    [OK] Removed
  Removing .env configuration file...
    [OK] Removed
  Stopping and removing Docker container...
    [OK] Container removed
  Removing Docker image...
    [OK] Image removed
  Removing rs-waybill from Claude Desktop config...
    [OK] Removed rs-waybill entry

========================================
Cleanup Complete!
========================================

Results:
  Cleaned: 5 item(s)

Your system is now clean.
You can run the installer again: powershell -ExecutionPolicy Bypass -File install.ps1
```

---

## Manual Cleanup (If You Prefer)

### Step 1: Remove Temporary Installers

**Windows:**
```powershell
# Remove Docker installer
Remove-Item "$env:TEMP\DockerDesktopInstaller.exe" -ErrorAction SilentlyContinue

# Remove Claude installer
Remove-Item "$env:TEMP\ClaudeSetup.exe" -ErrorAction SilentlyContinue
```

### Step 2: Remove Configuration Files

**In the installation directory:**
```powershell
# Remove .env file (contains your credentials)
Remove-Item ".env" -ErrorAction SilentlyContinue
```

### Step 3: Remove Docker Container and Image

**If Docker is running:**
```powershell
# Stop and remove container
docker stop rs-waybill-mcp
docker rm rs-waybill-mcp

# Remove image
docker rmi mcpwaybill-rs-waybill-mcp

# Or use docker-compose
docker-compose down
docker rmi $(docker images -q mcpwaybill*)
```

### Step 4: Clean Claude Desktop Configuration

**Option A: Remove just the rs-waybill entry** (Recommended)

Edit: `%APPDATA%\Claude\claude_desktop_config.json`

Remove this section:
```json
{
  "mcpServers": {
    "rs-waybill": {    ← Remove this entire block
      "command": "docker",
      "args": [...]
    }
  }
}
```

**Option B: Remove the entire config file** (Only if you have no other MCP servers)
```powershell
Remove-Item "$env:APPDATA\Claude\claude_desktop_config.json" -ErrorAction SilentlyContinue
```

---

## What Should You Keep?

### Keep These (DO NOT REMOVE)

1. **Docker Desktop** - If you want to use it
2. **Claude Desktop** - If you want to use it
3. **The distribution folder** - `rs-waybill-mcp-distribution`
4. **Installation scripts** - `install.ps1`, `cleanup.ps1`, etc.

### Remove These (Safe to remove)

1. ✅ Temporary installer files (`.exe` in `%TEMP%`)
2. ✅ `.env` file (if you entered wrong credentials)
3. ✅ Partial Docker containers/images
4. ✅ Partial Claude Desktop config

---

## After Cleanup: Re-running Installation

Once cleanup is complete, you can run the installer again:

```powershell
powershell -ExecutionPolicy Bypass -File install.ps1
```

**The installer will:**
- ✅ Skip Docker/Claude if already installed
- ✅ Create fresh `.env` file
- ✅ Build new Docker container
- ✅ Configure Claude Desktop correctly

---

## FAQ

### Q: I interrupted during Docker Desktop installation. Is Docker partially installed?

**A:** Possibly. Check if Docker Desktop appears in:
- Start Menu
- Programs and Features
- `C:\Program Files\Docker`

If it's there but not working:
1. Run cleanup script
2. Uninstall Docker Desktop from Control Panel
3. Run installer again

---

### Q: Will cleanup remove my Docker Desktop or Claude Desktop?

**A:** No! The cleanup script only removes:
- Temporary files
- Partial configurations
- Incomplete containers/images

It does NOT uninstall Docker Desktop or Claude Desktop.

---

### Q: I entered wrong credentials. Should I clean up?

**A:** Yes! Run the cleanup script to remove the `.env` file, then run the installer again with correct credentials.

---

### Q: Can I just ignore the partial installation and run installer again?

**A:** You can, but:
- ⚠️ Old `.env` may have wrong credentials
- ⚠️ Partial Docker containers may conflict
- ✅ Better to clean up first

---

### Q: The cleanup script found nothing. Is that normal?

**A:** Yes! If installation was interrupted very early (before creating any files), there's nothing to clean up. Just run the installer again.

---

## Quick Reference

### Cleanup Command
```powershell
powershell -ExecutionPolicy Bypass -File cleanup.ps1
```

### Manual Docker Cleanup
```powershell
docker-compose down
docker rmi mcpwaybill-rs-waybill-mcp
```

### Manual File Cleanup
```powershell
Remove-Item ".env" -Force
Remove-Item "$env:TEMP\DockerDesktopInstaller.exe" -Force
Remove-Item "$env:TEMP\ClaudeSetup.exe" -Force
```

### Re-run Installation
```powershell
powershell -ExecutionPolicy Bypass -File install.ps1
```

---

## Summary

✅ **Cleanup is optional but recommended**
✅ **Use the automated cleanup script** (easiest)
✅ **Won't remove Docker Desktop or Claude Desktop**
✅ **Safe to run multiple times**
✅ **After cleanup, re-run installer for fresh start**

**The cleanup script makes it easy to start fresh!** 🧹

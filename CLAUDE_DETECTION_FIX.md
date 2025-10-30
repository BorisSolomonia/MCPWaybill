# Claude Desktop Detection Fix - Version 2.4

## Issue Fixed

**Problem:** The installer was trying to download and install Claude Desktop even when it was already installed on the system.

**Root Cause:** The installer was checking only one installation path:
```
C:\Users\[User]\AppData\Local\Programs\Claude\Claude.exe
```

But Claude Desktop is actually installed at:
```
C:\Users\[User]\AppData\Local\AnthropicClaude\app-0.14.4\claude.exe
```

## Solution

Updated the Claude Desktop detection logic to check **multiple possible installation locations**:

### Detection Strategy

1. **Check new location** (current Claude Desktop installations)
   - Path: `%LOCALAPPDATA%\AnthropicClaude\`
   - Searches for `app-*` folders (e.g., `app-0.14.4`)
   - Looks for `claude.exe` in each app folder

2. **Check old location** (older Claude Desktop installations)
   - Path: `%LOCALAPPDATA%\Programs\Claude\Claude.exe`
   - For backward compatibility

3. **Check running process** (fallback detection)
   - Searches for running `claude.exe` process
   - Confirms Claude Desktop is installed if process is found

### Updated Code

```powershell
# Check multiple possible Claude Desktop installation locations
$claudeInstalled = $false

# Check new location: AnthropicClaude folder (current installations)
$anthropicClaudeDir = "$env:LOCALAPPDATA\AnthropicClaude"
if (Test-Path $anthropicClaudeDir) {
    $appDirs = Get-ChildItem -Path $anthropicClaudeDir -Directory -Filter "app-*"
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
    Write-Host "[OK] Claude Desktop is already installed"
    return $true
}
```

## Benefits

- **Accurate detection** - Works with current Claude Desktop installation paths
- **Backward compatible** - Still detects older installations
- **Robust** - Multiple fallback detection methods
- **Version-agnostic** - Works with any `app-*` version folder

## Tested Scenarios

| Scenario | Result |
|----------|--------|
| Claude Desktop at `AnthropicClaude\app-0.14.4\` | ✅ Detected correctly |
| Claude Desktop at `Programs\Claude\` (old path) | ✅ Detected correctly |
| Claude Desktop running but path unknown | ✅ Detected via process |
| Claude Desktop not installed | ✅ Proceeds with installation |

## Installation Behavior Now

**When Claude Desktop is already installed:**
```
[2/6] Checking Claude Desktop installation...
[OK] Claude Desktop is already installed

[Skips download and installation, continues to next step]
```

**When Claude Desktop is not installed:**
```
[2/6] Checking Claude Desktop installation...
[INFO] Claude Desktop not found. Attempting to install...
  Downloading Claude Desktop...
  Installing Claude Desktop...
[OK] Claude Desktop installed successfully
```

## Distribution Package

**Updated Package:** rs-waybill-mcp-distribution.zip
**Version:** 2.4
**Size:** 0.17 MB
**Status:** ✅ Ready for distribution

## Version History

- **v2.0** - Initial Docker-based installation
- **v2.1** - Added download retry logic
- **v2.2** - Added progress indicators
- **v2.3** - Auto-start Docker after installation
- **v2.4** - Fixed Claude Desktop detection (current)

## Summary

✅ **Claude Desktop detection now works correctly**
✅ **No unnecessary re-downloads or re-installations**
✅ **Supports multiple Claude Desktop installation paths**
✅ **Backward compatible with older installations**

---

**Version:** 2.4
**Date:** 2025-10-27
**Status:** ✅ Fixed and ready for distribution

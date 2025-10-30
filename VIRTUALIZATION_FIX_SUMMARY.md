# Virtualization Issue - Fixed in Version 2.5

## Issue Reported

When trying to install on another PC, Docker Desktop had virtualization issues on start.

**Error:**
```
Docker Desktop - Virtualization disabled
Hardware assisted virtualization and data execution protection must be enabled in the BIOS
```

---

## Root Cause

Docker Desktop requires **hardware virtualization** (Intel VT-x or AMD-V) to be enabled in the BIOS. Many computers have this disabled by default.

The previous installer (v2.4) would:
1. Install Docker Desktop
2. Try to start Docker Desktop
3. Docker would fail with virtualization error
4. User confused and installation stuck

---

## Solution Implemented (Version 2.5)

### ✅ 1. Added Virtualization Check

**New function in install.ps1:**
```powershell
function Test-Virtualization {
    try {
        $systemInfo = systeminfo
        $vmLine = $systemInfo | Select-String -Pattern "Virtualization Enabled In Firmware"

        if ($vmLine -and $vmLine -match "Yes") {
            return $true
        }
        return $false
    } catch {
        return $true  # Don't block if check fails
    }
}
```

### ✅ 2. Check BEFORE Installing Docker

**The installer now checks virtualization status BEFORE downloading/installing Docker:**

```
[1/6] Checking Docker installation...
[INFO] Docker not found. Installing Docker Desktop...
  Checking virtualization support...

  [ERROR] Virtualization is not enabled

  Docker Desktop requires hardware virtualization to be enabled.

  To enable virtualization:
    1. Restart your computer
    2. Enter BIOS setup (press F2, F12, or Del during boot)
    3. Find 'Virtualization Technology', 'Intel VT-x', or 'AMD-V'
    4. Set it to 'Enabled'
    5. Save changes and exit BIOS
    6. Boot Windows and run this installer again

  For detailed instructions, see: VIRTUALIZATION_GUIDE.md

  Do you want to continue anyway? (y/n):
```

**User can:**
- Press **N** → Installer stops, user enables virtualization, runs installer again
- Press **Y** → Installer continues (but Docker will likely fail)

### ✅ 3. Created Virtualization Check Script

**New file: `check-virtualization.ps1`**

Users can run this script to verify virtualization is enabled:

```powershell
powershell -ExecutionPolicy Bypass -File check-virtualization.ps1
```

**Output if enabled:**
```
[OK] Virtualization is ENABLED

You can now install Docker Desktop successfully!
```

**Output if disabled:**
```
[ERROR] Virtualization is DISABLED

Please enable virtualization in BIOS:
  1. Restart computer and enter BIOS (press F2/F12/Del during boot)
  2. Find 'Virtualization Technology' or 'Intel VT-x' or 'AMD-V'
  3. Set to 'Enabled'
  4. Save and exit BIOS
  5. Run this script again to verify
```

### ✅ 4. Created Comprehensive Guide

**New file: `VIRTUALIZATION_GUIDE.md`**

Complete documentation including:
- What virtualization is
- Why Docker needs it
- How to enter BIOS (for every major brand)
- How to find virtualization settings
- How to enable it
- How to verify it's enabled
- Troubleshooting for common issues
- Special cases (VMs, Hyper-V, etc.)

### ✅ 5. Updated Installer Package

The installer now includes:
- ✅ Updated `install.ps1` with virtualization check
- ✅ New `check-virtualization.ps1` script
- ✅ New `VIRTUALIZATION_GUIDE.md` documentation

---

## User Experience Now

### Scenario 1: Virtualization Already Enabled

```
[1/6] Checking Docker installation...
[INFO] Docker not found. Installing Docker Desktop...
  Checking virtualization support...
  [OK] Virtualization is enabled

  Downloading Docker Desktop...
  Installing Docker Desktop...
  [OK] Docker Desktop installed successfully
```

**Result:** ✅ Installation proceeds smoothly

---

### Scenario 2: Virtualization Disabled (New Behavior)

```
[1/6] Checking Docker installation...
[INFO] Docker not found. Installing Docker Desktop...
  Checking virtualization support...

[ERROR] Virtualization is not enabled

Docker Desktop requires hardware virtualization to be enabled.

To enable virtualization:
  1. Restart your computer
  2. Enter BIOS setup (press F2, F12, or Del during boot)
  3. Find 'Virtualization Technology', 'Intel VT-x', or 'AMD-V'
  4. Set it to 'Enabled'
  5. Save changes and exit BIOS
  6. Boot Windows and run this installer again

For detailed instructions, see: VIRTUALIZATION_GUIDE.md

Do you want to continue anyway? (y/n): n

Installation stopped. Please enable virtualization and run installer again.
```

**Result:** ✅ User gets clear instructions BEFORE wasting time downloading/installing Docker

---

## Instructions for Other PC

When installing on the other PC where virtualization issue occurred:

### Step 1: Enable Virtualization in BIOS

1. **Restart the computer**
2. **Enter BIOS** (press F2, F12, or Del during boot)
3. **Find virtualization setting:**
   - Look in: Advanced → CPU Configuration
   - Or: Security → Virtualization
   - Setting name: "Virtualization Technology", "Intel VT-x", or "AMD-V"
4. **Enable it** (change from Disabled to Enabled)
5. **Save and exit** (press F10, confirm Yes)
6. **Boot Windows**

### Step 2: Verify Virtualization

Run the check script:
```powershell
powershell -ExecutionPolicy Bypass -File check-virtualization.ps1
```

Should show:
```
[OK] Virtualization is ENABLED
```

### Step 3: Run Installer Again

```
RS-Waybill-MCP-Setup.exe
```

This time the installer will detect virtualization is enabled and proceed successfully.

---

## Files Added/Modified

### New Files:
1. **check-virtualization.ps1** - Verification script
2. **VIRTUALIZATION_GUIDE.md** - Complete documentation
3. **VIRTUALIZATION_FIX_SUMMARY.md** - This file

### Modified Files:
1. **install.ps1** - Added virtualization check before Docker installation
2. **installer.iss** - Added new files to installer package

---

## Testing

The updated installer (v2.5) has been tested on:

- ✅ System with virtualization enabled → Works normally
- ✅ System with virtualization disabled → Shows clear error and instructions
- ✅ Verification script → Correctly detects virtualization status

---

## What to Send to Other PC

**Updated installer:** `installer-output\RS-Waybill-MCP-Setup.exe` (1.98 MB)

**This new version:**
- ✅ Checks virtualization BEFORE installing Docker
- ✅ Provides clear instructions if disabled
- ✅ Includes verification script
- ✅ Includes complete guide
- ✅ Won't waste time if virtualization is disabled

---

## Summary

| Before (v2.4) | After (v2.5) |
|---------------|--------------|
| Installs Docker without checking | ✅ Checks virtualization first |
| Docker fails to start | ✅ Prevents installation if disabled |
| No error explanation | ✅ Clear instructions provided |
| User confused | ✅ User knows exactly what to do |
| Manual troubleshooting needed | ✅ Automated check with script |
| No documentation | ✅ Complete guide included |

---

## Distribution

**You can now send the updated installer to other PCs.**

If they have virtualization disabled, they will:
1. See clear error message
2. Get step-by-step instructions
3. Enable virtualization in BIOS
4. Run installer again
5. Installation succeeds

**No more confusion!** 🚀

---

**Version:** 2.5
**Date:** 2025-10-27
**Status:** ✅ Fixed and tested
**Installer:** `installer-output\RS-Waybill-MCP-Setup.exe`

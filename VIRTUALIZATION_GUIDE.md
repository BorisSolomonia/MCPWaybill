# Virtualization Guide - Docker Desktop Installation

## What is the Issue?

When installing the RS.ge Waybill MCP Server, you may encounter an error:

```
[ERROR] Virtualization is not enabled

Docker Desktop requires hardware virtualization to be enabled.
```

or after Docker installs, you might see:

```
Docker Desktop - Virtualization disabled
Hardware assisted virtualization and data execution protection must be enabled in the BIOS
```

---

## Why Does This Happen?

**Docker Desktop requires hardware virtualization** to create containers. This feature is built into modern CPUs but is often **disabled by default** in the BIOS.

### Virtualization Technologies:
- **Intel processors:** Intel VT-x (Virtualization Technology)
- **AMD processors:** AMD-V or SVM Mode

---

## ✅ Solution: Enable Virtualization in BIOS

### Step 1: Restart Your Computer

Click Start → Power → Restart

### Step 2: Enter BIOS Setup

During the boot screen (before Windows logo appears), press the appropriate key:

| Computer Brand | BIOS Key |
|----------------|----------|
| **Dell** | F2 or F12 |
| **HP** | F10 or Esc |
| **Lenovo** | F1 or F2 |
| **ASUS** | F2 or Del |
| **Acer** | F2 or Del |
| **MSI** | Del |
| **Toshiba** | F2 |
| **Samsung** | F2 |
| **Sony** | F1, F2, or F3 |
| **Generic PC** | Del or F2 |

**Tip:**
- Press the key **repeatedly** during boot
- Watch for message like "Press F2 to enter setup"
- If you miss it, restart and try again

### Step 3: Navigate BIOS Menu

BIOS interfaces vary, but look for **Virtualization** settings in one of these locations:

#### Option A: Advanced Menu
```
Advanced
  └── CPU Configuration
      └── Intel Virtualization Technology [Disabled]
```

#### Option B: Security Menu
```
Security
  └── Virtualization
      └── Intel VT-x [Disabled]
```

#### Option C: System Configuration
```
System Configuration
  └── Virtualization Technology [Disabled]
```

#### Option D: Processor Configuration
```
Advanced BIOS Features
  └── Processor Options
      └── Virtualization Technology [Disabled]
```

### Step 4: Enable Virtualization

Find one of these settings (name varies by manufacturer):

**For Intel Processors:**
- Intel Virtualization Technology
- Intel VT-x
- VT-x
- Virtualization Technology
- VT-d (also enable if available)

**For AMD Processors:**
- AMD-V
- SVM Mode
- Secure Virtual Machine

**Change the setting from `Disabled` to `Enabled`**

Use arrow keys to navigate, Enter to select, +/- to change values.

### Step 5: Save and Exit

1. Press **F10** (or look for "Save & Exit" option)
2. Confirm when prompted: "Save changes and exit?"
3. Select **Yes** or press **Y**
4. Computer will restart

---

## ✅ Verify Virtualization is Enabled

After Windows boots, verify virtualization is working:

### Method 1: Run Verification Script

Run this script from the installer folder:

```powershell
powershell -ExecutionPolicy Bypass -File check-virtualization.ps1
```

**Expected output:**
```
[OK] Virtualization is ENABLED

You can now install Docker Desktop successfully!
```

### Method 2: Manual Check

Open PowerShell and run:

```powershell
systeminfo | findstr /i "virtualization"
```

**Look for:**
```
Virtualization Enabled In Firmware: Yes
```

### Method 3: Task Manager

1. Open Task Manager (Ctrl+Shift+Esc)
2. Go to **Performance** tab
3. Click **CPU**
4. Look for **"Virtualization: Enabled"** at the bottom

---

## 🚀 After Enabling Virtualization

Once virtualization is enabled:

1. **Run the installer again:**
   ```
   RS-Waybill-MCP-Setup.exe
   ```

2. The installer will now detect virtualization:
   ```
   [1/6] Checking Docker installation...
     Checking virtualization support...
     [OK] Virtualization is enabled
   ```

3. Docker Desktop will install successfully

4. Installation will complete without issues

---

## ❓ Troubleshooting

### Issue 1: Can't Find BIOS Key

**Solution:**
1. Restart computer
2. Watch very carefully for message like:
   - "Press F2 for Setup"
   - "Press Del to enter BIOS"
3. Check your computer manual
4. Google: "[Your Computer Model] BIOS key"

### Issue 2: Can't Find Virtualization Option in BIOS

**Possible reasons:**

1. **Old CPU:** Your processor might not support virtualization
   - Check your CPU model online
   - Intel: Look for "VT-x" in specifications
   - AMD: Look for "AMD-V" in specifications

2. **Hidden in BIOS:** Try these menus:
   - Advanced
   - Security
   - System Configuration
   - Processor Configuration
   - Chipset Configuration

3. **Already Enabled:** It might already be enabled
   - Run the verification scripts to check

### Issue 3: Virtualization Still Shows as Disabled After Enabling

**Solution:**
1. Go back into BIOS
2. Verify the setting is still **Enabled**
3. Check if there's a **second virtualization option** (VT-d) and enable it too
4. Some systems require **disabling Secure Boot** first:
   - Go to Security or Boot menu
   - Set Secure Boot to **Disabled**
   - Then enable Virtualization
   - Re-enable Secure Boot after

### Issue 4: BIOS Password Protected

**Solution:**
- Contact your IT administrator (for work computers)
- Contact computer manufacturer (for personal computers)
- Check computer manual for default password

### Issue 5: Virtualization Grayed Out in BIOS

**Possible causes:**

1. **Hyper-V already installed:**
   - Hyper-V locks virtualization
   - This is actually fine - Docker will use Hyper-V
   - Continue with installation

2. **BIOS needs update:**
   - Check manufacturer's website for BIOS updates
   - Follow their update instructions carefully

---

## 🖥️ Special Cases

### Windows Home Edition

Windows Home doesn't include Hyper-V, but Docker Desktop works fine with:
- **WSL 2** (Windows Subsystem for Linux)

The installer will configure this automatically if you have Windows Home.

### Virtual Machines

If you're installing on a **virtual machine** (VMware, VirtualBox, Hyper-V):

1. **VMware:**
   - VM must be powered off
   - Edit VM settings → Processors
   - Enable "Virtualize Intel VT-x/EPT" or "Virtualize AMD-V/RVI"

2. **VirtualBox:**
   - VM must be powered off
   - Settings → System → Acceleration
   - Enable "VT-x/AMD-V"
   - Enable "Nested Paging"

3. **Hyper-V:**
   - Run in PowerShell (as admin):
     ```powershell
     Set-VMProcessor -VMName "YourVMName" -ExposeVirtualizationExtensions $true
     ```

---

## 📋 Quick Reference

### Check Virtualization Status

```powershell
# Quick check
systeminfo | findstr /i "virtualization"

# Or run the check script
powershell -ExecutionPolicy Bypass -File check-virtualization.ps1
```

### Expected Output (Enabled)
```
Virtualization Enabled In Firmware: Yes
```

### Expected Output (Disabled)
```
Virtualization Enabled In Firmware: No
```

---

## 🎯 Summary Checklist

Before installing RS.ge Waybill MCP Server:

- [ ] Check if virtualization is enabled:
  ```powershell
  systeminfo | findstr /i "virtualization"
  ```

- [ ] If disabled:
  - [ ] Restart computer
  - [ ] Enter BIOS (F2/F12/Del)
  - [ ] Find Virtualization Technology setting
  - [ ] Change to Enabled
  - [ ] Save and exit (F10)

- [ ] After enabling:
  - [ ] Verify it's enabled (run systeminfo command)
  - [ ] Run RS-Waybill-MCP-Setup.exe
  - [ ] Installer should proceed without errors

---

## 📞 Still Need Help?

If you're still having issues after following this guide:

1. **Check your specific computer model:**
   - Google: "[Your Computer Model] enable virtualization"
   - Look for official guides from manufacturer

2. **Verify CPU support:**
   - Google: "[Your CPU Model] virtualization support"
   - Check CPU specifications

3. **Contact support:**
   - Provide error messages
   - Provide CPU model
   - Provide computer brand/model
   - Mention you followed this guide

---

## 🔗 Additional Resources

### Official Documentation:
- [Docker Desktop Windows Installation](https://docs.docker.com/desktop/install/windows-install/)
- [Intel VT-x Overview](https://www.intel.com/content/www/us/en/virtualization/virtualization-technology/intel-virtualization-technology.html)
- [AMD-V Overview](https://www.amd.com/en/technologies/virtualization)

### BIOS Guides by Manufacturer:
- [Dell BIOS Guide](https://www.dell.com/support/kbdoc/en-us/000124139/how-to-enable-or-disable-intel-virtualization-technology)
- [HP BIOS Guide](https://support.hp.com/us-en/document/c03527628)
- [Lenovo BIOS Guide](https://support.lenovo.com/us/en/solutions/ht500006)

---

**Version:** 2.5
**Status:** ✅ Complete guide
**Installer now checks virtualization automatically!**

The installer will detect if virtualization is disabled and show clear instructions before attempting Docker installation.

# ⚡ WindowsAcolyte

> 🧰 **Unified WPF launcher for Windows utility scripts**
> 🚀 One-click install via PowerShell
> 🎨 **Dynamic Light/Dark Theme**

---

## 🟢 Quick Start

Choose **Local installation** to keep the app on this PC, or **Online run** for a temporary session. Both options retrieve the starter from the web and require an internet connection at every launch.

### ⚡ Local installation - install or update, then launch

These commands install or update the app in `%LOCALAPPDATA%\WindowsAcolyte`, then launch it. Choose either the Website or GitHub command below. Both perform the same local installation.

> Use a regular PowerShell window. If PowerShell 7 is missing, the starter offers to install the official Microsoft-signed 7.6 LTS MSI. Choose Yes and approve the Windows administrator prompt. After successful installation and verification, the selected WindowsAcolyte start continues automatically. Existing supported system-wide or official Store installations are reused.

**Local installation via Website**

```powershell
irm https://windowsacolyte.de | iex
```

**Local installation via GitHub**

```powershell
irm "https://raw.githubusercontent.com/ReAlNoMo/WindowsAcolyte/main/Start-WindowsAcolyte.ps1" | iex
```

---

### Online run - download and launch a temporary session

The `-OnlineRun` switch selects this mode. These commands download the app files into a temporary administrator-protected directory for the session. Choose either source below.

**Temporary online run via Website**

```powershell
& ([scriptblock]::Create((irm https://windowsacolyte.de))) -OnlineRun
```

**Temporary online run via GitHub**

```powershell
& ([scriptblock]::Create((irm https://raw.githubusercontent.com/ReAlNoMo/WindowsAcolyte/main/Start-WindowsAcolyte.ps1))) -OnlineRun
```

PowerShell 7 is a persistent system-wide prerequisite, including in Online mode. Missing PowerShell is offered for installation before launching the temporary app session. Accepting the offer installs it and then continues the Online start automatically. Online mode verifies the release in a temporary administrator-protected directory under Program Files. The runner waits for the app to close before cleanup. Profiles, backups and logs use their persistent locations. A cleanup failure or detected reparse point leaves the directory in place and shows a warning.

---

### Install PowerShell 7 manually from PowerShell

Open Windows PowerShell and run the following command. Accept any installation prompts. This requires WinGet (App Installer).

**Install PowerShell 7**

```powershell
winget install --id Microsoft.PowerShell --exact --source winget
```

After installation, close the terminal and open a new PowerShell window so it picks up the updated environment.

**Start PowerShell 7**

```powershell
pwsh
```

**Check the version inside the new PowerShell 7 session**

```powershell
$PSVersionTable.PSVersion
```

The reported major version should be `7`. Then continue with the WindowsAcolyte commands above.

WinGet's default PowerShell package is installed per user. For WindowsAcolyte, use the same Windows account for the installation and administrator approval. If you use a different administrator account, choose a system-wide MSI installation. If WinGet is unavailable, use the official installation options in [Microsoft's PowerShell installation guide](https://learn.microsoft.com/en-us/powershell/scripting/install/install-powershell-on-windows).

---

### Choose how to start WindowsAcolyte

| Choice | What happens | Internet required? |
|---|---|---|
| **Local installation (commands above)** | Installs or updates `%LOCALAPPDATA%\WindowsAcolyte`, then runs a verified copy from a protected temporary directory. | Yes |
| **Installed local starter (command below)** | Starts from the installed starter, updates the per-user cache and runs a protected copy. | Yes |
| **Online run (`-OnlineRun`)** | Downloads and runs a protected copy for this session. The per-user installation is left intact. | Yes |

**GitHub** and **Website** select where the starter is retrieved. The Website currently redirects to the GitHub starter; both modes use GitHub for the version check and application files. All four newly created desktop shortcuts download their starter from the selected source every time. The separately installed local starter is a local entry point, but still requires an online update check:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -STA -File "$env:LOCALAPPDATA\WindowsAcolyte\Start-WindowsAcolyte.ps1"
```

Each checked start selects a GitHub commit. Install mode updates the per-user cache. After administrator approval, the runner verifies files in a protected directory and runs the release copy. It downloads files from the pinned commit when cached bytes are missing or differ. Download, verification and update failures block startup. Git hashes verify content against the selected commit.

Online sessions retain profiles, backups and logs in their persistent locations. Temporary cleanup can be incomplete after forced termination, a cleanup error or a detected reparse point. See the [project overview](docs/README.md#installation-and-cli) for update-only and developer commands.

---

## ⚙️ Requirements

| Requirement | Details |
|------------|--------|
| 🟦 PowerShell | The Windows PowerShell 5.1-compatible starter offers to install missing PowerShell 7 system-wide, then continues startup automatically. An existing official Store installation is also supported. |
| 🪟 Windows | 10 / 11 (WPF required) |
| 🔐 Admin | The application requests administrator privileges at startup; Windows may show a UAC prompt. |

**Current version:** `v2.1.19`

### Shared processing indicator

Every module opens through the same loading scope. Button, toggle, menu-item and selection actions are tracked centrally. When work takes longer than about 200 ms, a shared **Processing...** overlay displays a rotating ring and the current task. Fast actions finish without flashing the overlay. Registered background tasks keep it visible until completion, even after their initiating click returns. Overlapping scopes do not close each other's indicator.

The indicator has its own WPF STA dispatcher so it can appear and animate during existing synchronous operations, including Explorer view-cache and Gaming Optimizer hardware/status checks. It uses a non-activating peer window rather than a native owner on the main UI thread: that cross-thread owner connection could block `Window.Show()` during real module loading. Client bounds and window order are synchronized explicitly, keeping the overlay above the app and below other windows already above it. This does not make the operations faster or move them to a worker: the underlying module remains unavailable while it is busy. The overlay supports Light/Dark, blocks repeated mouse/keyboard actions, hides when the app is minimized and yields to owned confirmation/file dialogs. Cancellable background tasks expose **Cancel** (also Escape); the indicator remains until their normal cleanup completes. Closing uses the existing active-operation warning.

The central tracker covers current UI entry points; future asynchronous work must use `Register-PTSActiveOperation` / `Unregister-PTSActiveOperation` for its full lifetime. Code invoked without a UI event can use `Start-PTSProcessing` / `Stop-PTSProcessing` in `try/finally`. A moving ring indicates that the display service is alive; it is not a measured percentage or a guarantee that an external process is progressing.

---

# 🧰 Modules (12 Total)

The application requests administrator privileges at startup. Module labels below indicate whether the module's operations themselves require elevation; they do not indicate that the app runs without elevation.

---

## 🎨 Dark Mode
> **Global theme toggle** for the entire UI. Each launch starts in Dark mode.

| Light Mode | Dark Mode |
|---|---|
| <img src="https://raw.githubusercontent.com/ReAlNoMo/WindowsAcolyte/main/screenshots/00-main-window-light.png" alt="WindowsAcolyte main window light mode" width="420"> | <img src="https://raw.githubusercontent.com/ReAlNoMo/WindowsAcolyte/main/screenshots/00-main-window-dark.png" alt="WindowsAcolyte main window dark mode" width="420"> |

- Toggle button (bottom-left sidebar)
- **Light + Dark themes** (all 50+ colors)
- Dynamic brush updates in real-time
- **Persistent across all modules**
- Logo border auto-adjusts
- All native controls + custom elements

---

## 🔒 1. Hash Verifier
> **Category:** Security
> **Module operations:** No additional administrator requirement; the app runs elevated.

<img src="https://raw.githubusercontent.com/ReAlNoMo/WindowsAcolyte/main/screenshots/01-hash-verifier.png" alt="Hash Verifier module" width="720">

### ✔ What it does
- Generate file hashes (SHA-256, SHA-512, SHA-384, SHA-1, MD5)
- Compare computed hash against an expected value
- Detect tampering or file corruption
- Live progress bar with percentage display
- Activity log with timestamps and status codes
- Background processing via Runspace + DispatcherTimer (non-blocking UI)

💡 **Use case:** Verify downloads before execution
🪶 **Windows changes:** None

---

## 🗂️ 2. Explorer View Normalizer
> **Category:** Windows Tools
> **Admin:** ⚠️ Yes

<img src="https://raw.githubusercontent.com/ReAlNoMo/WindowsAcolyte/main/screenshots/02-explorer-view-normalizer.png" alt="02-explorer-view-normalizer" width="720">


### ✔ What it does
- Lets you compose global Explorer defaults using checkbox fields
- Splits settings list into **Already Set** and **Not Selected**
- Checks all settings on module load and shows current state immediately
- Reset saved Explorer folder views
- Force **Details view** across all normal folder types
- Set grouping to **None** in discovered Windows folder-type defaults and existing Explorer/Open/Save view records
- Sort by **Name (ASC)**
- Apply columns: **Name**, **Date modified**, **Type**, **Size**
- Show hidden files
- Show file extensions
- Keep protected operating system files hidden
- Disable Compact View
- Enable Details Pane and keep Preview Pane available
- Optional: use **small desktop icons** (`IconSize=32`)
- Disable Folder Type Discovery with `FolderType = NotSpecified`
- Discover installed folder types rather than using a fixed GUID list, including Downloads, libraries, storage-provider and search variants
- Clear Shell Bags, BagMRU, Desktop/Defaults Streams, and common Open/Save dialog view caches
- Optionally restart the current user's desktop Explorer shell after applying settings
- Apply changes **selected options only**; unchecked options remain unchanged
- Save a typed, current-user folder-view backup before applying; abort if the backup fails
- **Restore View Backup** lets you select a view snapshot (latest preselected) and confirm restore, first saving the pre-restore state as a rescue snapshot
- Apply/restore runs in a background worker with navigation protection; a failure stops subsequent steps
- Automatic recheck runs immediately after apply so new states are shown without manual refresh

⚠️ **Important**
> Close Explorer windows and applications with Open/Save dialogs before applying, then reopen them (or select the optional Explorer restart). Running applications can retain old views in memory. **Disable grouping** preserves saved per-folder columns and other unrelated values, but clears legacy binary Apply-to-Folders defaults. The separate **Reset saved folder views/cache** action removes saved layouts and dialog history. Both are covered by view backups.
>
> Backups are stored in `%LOCALAPPDATA%\WindowsAcolyte\ExplorerViewBackups`. Restore replaces captured view/template/history keys, including newer customizations; it does not restore unrelated Explorer options such as hidden-file visibility. Backups can contain folder history: keep them private.
>
> Registry status checks template coverage and stored conflicts; it does not inspect live windows. Special Shell views and custom application dialogs can differ. Major Windows upgrades or repair installs can remove user templates; reapply if necessary. `UseAutoGrouping=0` is a legacy hint, not a universal grouping lock. The experimental `FWF_NOGROUPING` flag is not applied without a validated runtime path.

### 🧠 Registry Changes
```reg
HKCU:\...\Shell\Bags\AllFolders\Shell\*
  LogicalViewMode  = 1
  Mode             = 4
  GroupView        = 0
  GroupBy          = ""
  GroupByKey:PID   = 0
  GroupByDirection = 1
  Sort             = Name ascending (REG_BINARY)
  ColInfo          = Name, Date modified, Type, Size (REG_BINARY)
  FolderType       = NotSpecified

HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\FolderTypes\<type>\TopViews\<view>
  GroupBy          = "" (REG_SZ; explicit None, not deletion)
  GroupAscending   = 1

HKCU:\...\Shell\Bags\<bag>\{Shell,ComDlg,ComDlgLegacy}\<type>
  GroupView        = 0
  GroupByKey:FMTID = {00000000-0000-0000-0000-000000000000}
  GroupByKey:PID   = 0

HKCU:\...\Explorer\Streams\Defaults
  Removed after backup when disabling grouping (legacy binary template overrides)

HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced
  Hidden           = 1
  HideFileExt      = 0
  ShowSuperHidden  = 0
  UseCompactMode   = 0
  UseAutoGrouping  = 0 (optional legacy hint)
```

The grouping repair merges missing machine folder-type defaults into the current user's template catalog, leaves existing unrelated values intact, and also sets AllFolders defaults for Shell, ComDlg and ComDlgLegacy. Machine-wide HKLM defaults are never changed. Other checkboxes retain their individual registry actions.

Technical background: [WinSetView implementation](https://github.com/LesFerch/WinSetView/blob/main/src/WinSetView.ps1), [folder-view behavior and limitations](https://lesferch.github.io/WinSetView/Manual.html), [Microsoft FOLDERFLAGS](https://learn.microsoft.com/en-us/windows/win32/api/shobjidl_core/ne-shobjidl_core-folderflags).

---

## 🧪 3. Hardware Inventory
> **Category:** Diagnostics
> **Admin:** ⚠️ Yes

<img src="https://raw.githubusercontent.com/ReAlNoMo/WindowsAcolyte/main/screenshots/03-hardware-inventory.png" alt="03-hardware-inventory" width="720">


### ✔ What it does
- System / Mainboard info (manufacturer, model, BIOS version and date)
- CPU details (cores, clock speed, socket, cache sizes, driver version)
- RAM slots (capacity, speed, manufacturer, part number, serial number)
- GPU (VRAM, resolution, driver version and date)
- Storage drives and logical partitions (size, free space, file system)
- Network adapters (MAC, driver, IP address)
- Audio devices with driver info
- PnP driver list sorted by class and device name when the report is generated
- Styled **HTML report** saved to the Desktop
- Background processing with progress bar

📄 **Output**
```
Desktop\Hardware_Report_YYYY-MM-DD_HH-MM.html
```

### ✨ Features
- Dark-themed HTML report
- Static tables; the driver list is sorted when generated
- Activity log with timestamps
- Re-open last report button
- Concurrent background processing

🪶 **Windows changes:** None (read-only)

---

## 🧱 4. Sandboxie Browser Launcher
> **Category:** Security
> **Module operations:** No additional administrator requirement; the app runs elevated.

<img src="https://raw.githubusercontent.com/ReAlNoMo/WindowsAcolyte/main/screenshots/04-sandboxie-browser-launcher.png" alt="04-sandboxie-browser-launcher" width="720">


### ✔ What it does
- Launch browsers sandboxed via Sandboxie-Plus
- Private / Incognito mode per browser
- Auto-detect installed browsers on launch
- 6 supported browsers
- Configurable sandbox name
- Prerequisite check (Sandboxie-Plus + each browser)
- Status display and activity log

### 🌐 Supported Browsers

| Browser | Incognito | Private Mode | Auto-Detect |
|---------|-----------|--------------|------------|
| Chrome | ✅ | N/A | ✅ |
| Chromium | ✅ | N/A | ✅ |
| Firefox | N/A | ✅ | ✅ |
| Brave | ✅ | N/A | ✅ |
| Vivaldi | N/A | ✅ | ✅ |
| LibreWolf | N/A | ✅ | ✅ |

⚠️ **Requirements**
- Sandboxie-Plus installed
- At least one supported browser installed

### 🧠 UI Features
- ✅ One button per browser (auto-disabled if not installed)
- ✅ Configurable sandbox name field
- 🔍 Prerequisite check on load (Sandboxie-Plus + all browsers)
- 🪵 Activity log

💡 **Use case**
> Safely browse untrusted websites, test malware links, isolate browsing activity

---

## 🎮 5. Windows 11 Gaming Optimizer
> **Category:** Gaming Performance
> **Admin:** ⚠️ Yes

<img src="https://raw.githubusercontent.com/ReAlNoMo/WindowsAcolyte/main/screenshots/05-gaming-optimizer.png" alt="05-gaming-optimizer" width="720">


> 🚀 **38 selectable options** include six optional input/USB settings and three additional opt-in experiments. Separate controls offer desktop pointer speed, local Windows Update status and a guided display experiment.

---

### Grouped list and anti-cheat compatibility

All 38 tweaks appear in one scrolling list under nine headings. Each row shows target status, pending selection, tweak name, risk and compact indicators for restart, opt-in and anti-cheat conflicts. Details and Reset remain present on every row; Reset is disabled when it cannot be used. Hover over any part of a row to highlight it across the full width in either theme. On narrow views the restart and opt-in notes are accessible from the risk label tooltip and Details.

**Find next** jumps to a name or technical match and can use the chosen status to narrow the matches. All rows remain in the list. **Details** opens a separate dialog with explanations, configuration status, effects and reset conditions.

| Status | Meaning |
|---|---|
| APPLIED | The requested target configuration is present. For an OFF option, the feature is configured OFF; this is not a claim that the feature is enabled. |
| NOT APPLIED | The target is not present (internally MISSING). The existing configuration can still be a valid default; users do not need to apply everything. |
| ALTERNATIVE | The other mutually exclusive priority preset is active. Applying this preset replaces it. |
| UNAVAILABLE | The current setup does not support this control. |
| CHECK ERROR | Current state is unknown because readback failed; it is not labeled MISSING and selection is disabled. |

Risk is not a benefit rating. Checkboxes select pending changes, rather than acting as an on/off-state indicator. Optional input/USB controls and the CEIP, BITS and memory-compression experiments require opt-in. The fixed action bar opens **Review changes**, listing every selected target, expected effect, risk, restart requirement, shared/reset consequences and backup choices before **Apply reviewed changes**. Existing high-risk/accessibility confirmations and backup-failure gates still apply.

The fixed toolbar groups backup preferences, selection, anti-cheat, profiles and maintenance. **Select all** selects every eligible standard tweak. **Select low risk**, **Select medium risk** and **Select high risk** each replace the pending selection with the eligible standard tweaks of that risk. **Clear selection** is beside **Review changes**. Optional items are excluded from all four bulk actions. Profile Load and Save are separate buttons. The activity log shows up to three lines at a time. Pointer speed and local Windows Update tools are available below the tweak list.

**Deselect FACEIT conflicts** and **Deselect VALORANT conflicts** remove pending **Memory integrity → Off** and **VBS → Off** changes. Both vendors can require these protections. The log identifies matching OFF targets that are already recorded as applied. The buttons operate only on pending selections and do not verify game readiness. After loading a profile or using bulk selection, run the relevant compatibility action again. Check the client message for TPM 2.0, Secure Boot, virtualization/IOMMU and other device-specific requirements. [FACEIT requirements](https://support.faceit.com/hc/en-us/articles/12452232454940-Enabling-Security-Requirements) · [FACEIT VBS and IOMMU FAQ](https://support.faceit.com/hc/en-us/articles/23117181142556-Windows-Security-Requirements-FAQ) · [Riot Vanguard requirements](https://support.riotgames.com/en-us/riot/performance/vanguard-security-requirements)

Technical wording was checked against the source operations and relevant Microsoft documentation: [memory integrity](https://learn.microsoft.com/en-us/windows/security/hardware-security/enable-virtualization-based-protection-of-code-integrity), [MMCSS](https://learn.microsoft.com/en-us/windows/win32/procthread/multimedia-class-scheduler-service), [USB selective suspend](https://learn.microsoft.com/en-us/windows-hardware/drivers/usbcon/usb-selective-suspend), [windowed-games optimization](https://support.microsoft.com/en-us/windows/hardware/display-graphics/optimizations-for-windowed-games-in-windows-11). Readback still does not prove runtime activation or a game-performance improvement.

### ⚙️ Configuration and Risk

| Configuration | Scope | Reboot | Risk |
|---|---|---|---|
| HVCI / VBS OFF | Security configuration; reduces protection | Yes | High |
| GPU scheduling ON | Driver- and hardware-dependent scheduling request | Yes | Compatibility dependent |
| GameDVR OFF | Disables recording configuration | Yes | Recording features affected |
| Spectre/Meltdown overrides | Security mitigation configuration | Yes | High |
| Experimental NVMe override | Stored override; driver activation unverified | Yes | Experimental |
| Win32Priority preset | Competitive / AAA scheduling configuration | No | Workload dependent |
| Network throttling OFF | Multimedia network throttling configuration | No | Workload dependent |

The project does not supply benchmark evidence for universal FPS, latency or ping improvements. `APPLIED` confirms configuration readback, not a measured performance gain.
---

### ⚙️ Complete Tweaks List (38 Selectable Options)

| ID | Option | Configuration checked |
|----|--------|-----------------------|
| 1 | HVCI OFF | HVCI + VBS registry flags |
| 2 | VBS configuration OFF | VBS registry flag; does not remove Virtual Machine Platform |
| 3 | GameDVR recording OFF | User flag + machine policy |
| 4 | Spectre/Meltdown configuration OFF | Override + mask; high risk |
| 5 | Ultimate Performance | Active plan identity |
| 6 | Power throttling OFF | PowerThrottlingOff |
| 7 | System responsiveness 10 | MMCSS `SystemResponsiveness` DWORD `10` (restart required). Reset writes `20`. |
| 8 | Network throttling OFF | NetworkThrottlingIndex = 0xFFFFFFFF |
| 9 | Competitive priority | Win32PrioritySeparation = 36 (0x24) |
| 10 | AAA priority | Win32PrioritySeparation = 24 (0x18); alternative to #9 |
| 11 | Startup delay OFF | StartupDelayInMSec |
| 12 | GPU scheduling ON | HwSchMode; runtime support not verified |
| 13 | Game Mode ON | AutoGameModeEnabled |
| 14 | Legacy fullscreen flags | Both GameDVR compatibility flags; not the windowed-games switch |
| 15 | Games scheduling High | Scheduling Category |
| 16 | Nagle/ACK configuration | Three values per active physical Ethernet/Wi-Fi adapter |
| 17 | Advanced TCP configuration | Autotuning, RSS, RSC, ECN, timestamps |
| 18 | Transparency OFF | EnableTransparency |
| 19 | Window animations OFF | MinAnimate |
| 20 | Menu delay 0 | MenuShowDelay |
| 21 | Taskbar animations OFF | TaskbarAnimations |
| 22 | NTFS last-access updates OFF | Numeric NTFS flags, including system-managed states |
| 23 | NTFS 8.3 creation OFF | Global numeric policy = 1 |
| 24 | Experimental NVMe override | Registry override only; build 26100+, driver activation not verified |
| 25 | Paging executive OFF | DisablePagingExecutive |
| 26 | Telemetry policy request | AllowTelemetry + DiagTrack startup/status |
| 27 | Search history OFF | IsDeviceSearchHistoryEnabled |
| 28 | Share across devices OFF | CdpSessionUserAuthzPolicy |
| 29 | Dynamic lighting OFF | Both managed lighting flags |
| 30 | USBHUB3 selective-suspend override (optional) | `DisableSelectiveSuspend` exists as REG_DWORD `1`; driver effect not verified |
| 31 | USB root hubs: prevent power-off (optional) | Every present, supported root hub has `MSPower_DeviceEnable.Enable=False`: **Allow the computer to turn off this device to save power is unchecked** |
| 32 | Filter Keys + activation shortcut OFF (optional) | Live Windows API flags: feature and Right Shift shortcut disabled; original timing preferences preserved |
| 33 | Sticky Keys + activation shortcut OFF (optional) | Live Windows API flags: feature and five-times-Shift shortcut disabled; other persistent preferences preserved |
| 34 | Active-plan USB selective suspend OFF (optional) | Current plan GUID and separate AC/DC indexes, both `0` (Disabled) |
| 35 | Enhance Pointer Precision OFF (optional comfort) | Live Windows mouse acceleration flag `0`; thresholds and pointer speed unchanged |
| 37 | CEIP tasks OFF (experimental) | `Consolidator` and `UsbCeip` when present |
| 38 | BITS background bandwidth (experimental) | Five policy values for 2,048 kbit/s between 18:00 and 23:00 local time, using available idle bandwidth outside this window |
| 39 | Memory compression ON (experimental) | `Get-MMAgent.MemoryCompression=True`, set with `Enable-MMAgent -MemoryCompression` |

### Experimental system and display settings

Select these experiments individually and compare repeatable runs before retaining them. CEIP appears under **Privacy**, BITS under **Network**, and memory compression under **Memory**. All three show **MEDIUM RISK**. The orange **(experimental)** suffix also identifies the NVMe and USBHUB3 overrides. CEIP, BITS and memory compression are excluded from bulk selection. A saved profile can restore an explicitly saved selection and still requires review before Apply. All three save the original configuration in the protected `%ProgramData%\WindowsAcolyte\GamingOptimizer` directory before changing it. Reset restores those saved values, including the absence of a BITS policy value. If Reset fails, the baseline remains available.

- **CEIP tasks OFF** disables `Consolidator` and, if present, `UsbCeip` in Task Scheduler under `Microsoft\Windows\Customer Experience Improvement Program`. A missing `Consolidator` prevents Apply. Reset needs the backed-up tasks to be present again if one is removed.
- **BITS background bandwidth** sets a recurring local-time window of 18:00–23:00, with a 2,048 kbit/s cap during the window and available idle bandwidth outside it. This targets BITS background transfers. It may prolong downloads and does not limit all Windows Update or network traffic. Domain or MDM policy can override local values. See [Microsoft BITS group policies](https://learn.microsoft.com/en-us/windows/win32/bits/group-policies) and [BITS Policy CSP](https://learn.microsoft.com/en-us/windows/client-management/mdm/policy-csp-bits).
- **Fixed refresh (experimental)** opens a short guide and the Windows Display settings. Under **Advanced display**, select the gaming monitor, record the original DRR and refresh-rate settings, turn off DRR if available, then select the highest fixed rate at the same resolution. Windows performs and confirms the mode change. Keep FreeSync/G-SYNC as configured and restore your original settings from the same Windows page. This guided change has no app-managed baseline or profile entry. [Microsoft refresh-rate guide](https://support.microsoft.com/en-gb/windows/hardware/display-graphics/change-the-refresh-rate-on-your-monitor-in-windows).
- **Memory compression ON** calls `Enable-MMAgent -MemoryCompression`, equivalent to `Enable-MMAgent -MC`. Status reads the `MemoryCompression` flag from `Get-MMAgent`. The original Boolean state is saved before Apply. Reset restores it, enabling or disabling compression only when needed. Missing commands are unavailable, and failed or malformed status reads show **CHECK ERROR** and block Apply. Other MMAgent features and page-file settings are preserved. Compression uses CPU time, and the effect on gaming depends on memory pressure and the workload. **APPLIED** confirms the flag. Compressed-page activity and performance require separate measurement. [Microsoft Enable-MMAgent](https://learn.microsoft.com/en-us/powershell/module/mmagent/enable-mmagent), [Microsoft Disable-MMAgent](https://learn.microsoft.com/en-us/powershell/module/mmagent/disable-mmagent).
- **Existing settings** include PCIe link-state power management in the separate Ultimate Performance plan (AC and DC disabled on that managed plan) and the MMCSS responsiveness value in option #7. The latter requires a restart. Neither change is duplicated here.
- Compare input latency with a suitable measurement method. Use LatencyMon for DPC/ISR execution and interrupt activity, and CapFrameX for average FPS, 1% and 0.1% lows, frametimes and frame pacing. Record the original state, change one setting at a time and repeat the same scenario. Benefits depend on the hardware and workload.

### Input & USB Stability - Optional

All six options (#30-35) target troubleshooting, prevention of accidental accessibility activation or desktop comfort, not higher FPS. They start unselected and are excluded from all risk-based bulk choices and **Select all**. Select them individually; explicitly saved profiles can also select them. No settings are changed merely by opening the module or checking status.

- **USBHUB3 override (experimental):** sets `HKLM\SYSTEM\CurrentControlSet\Services\USBHUB3\DisableSelectiveSuspend` to DWORD `1`. This exact driver override is not reliably documented across Windows versions. `APPLIED` confirms the stored value/type, not that the driver honors it or disconnects are fixed.
- **Root-hub power permission:** clears the device power-off permission on all currently present USB root hubs with an unambiguous supported WMI provider. Unsupported hubs block Apply before any device write. Other USB devices and wake permissions are untouched; devices are not disabled or reconnected.
- **Filter Keys / Sticky Keys:** separate opt-in options disable the feature and its activation shortcut, with an explicit accessibility warning before Apply. Do not disable assistive features you need. Original Filter Keys timings and unrelated persistent flags are preserved. Live state is read/set using `SystemParametersInfoW` with preference persistence and change notification, not by guessing registry values. Reset restores original preferences; it does not replay transient held/latched modifier keys. No universal raw-input latency improvement is claimed.
- **Active power-plan USB policy:** sets selective suspend to Disabled for both AC and DC and displays current indexes separately. Each edited plan GUID keeps its own baseline across repeated Apply and plan switches. Settings are re-applied if that plan is still active; Reset does not deliberately select an inactive saved plan. Missing plans or partial failures retain the recovery baseline. This policy overlaps the separate Ultimate Performance module: applying that module again can overwrite a restored value. Microsoft recommends leaving selective suspend enabled unless addressing a specific problem.
- **Enhance Pointer Precision:** optional desktop/non-Raw comfort setting only; threshold values and pointer speed remain unchanged. Genuine Raw Mouse Input bypasses Windows pointer ballistics. No FPS, latency or connection gain is claimed.
- Before changing an optional input/USB setting, its original values are saved under `%ProgramData%\WindowsAcolyte\GamingOptimizer`. Machine USB baselines and per-user input baselines are separate; input filenames include the Windows user SID and reject another user's baseline. The target is the user running the elevated app, not every logged-in user. Repeated Apply preserves originals, including after partial failures. Reset restores originals, not guessed defaults. Without an app backup, Reset leaves existing settings unchanged.
- Disconnected hubs retain their backup: reconnect and retry Reset. New hubs require **Recheck All** and explicit Apply. Backups survive app updates; successful full restoration archives the baseline.
- The original USB driver/hub options use the existing reboot prompt; input preferences and power-plan policy do not request a reboot. No USB device restart occurs. None of these options guarantees a cure for faulty cables, drivers or devices.

**Additional explicit controls in this group:**

- **Pointer Speed:** slider `1-20`, initialized from current Windows state. Moving it only selects a target; **Apply Speed** performs the change and verifies readback. **Reset Speed** restores the saved original. This changes desktop/non-Raw speed, not sensor DPI. It is independent of acceleration, excluded from profile save/load, and included in **Reset Managed Settings** only if a baseline exists.
- **Read Local Update Status:** reads Windows version, the most recent successful installation within the last 100 local update-history events, and Windows Update's pending-reboot status. It does not perform an online scan or claim that Windows is fully up to date. Errors remain visibly unknown/unavailable. **Open Windows Update** only opens `ms-settings:windowsupdate`; the tool does not request installation or restart.

No queue-size, HPET, timer, keyboard-repeat or wake-permission tweaks were added, and no background programs or drivers are automatically removed.

API references: [WMI power management](https://learn.microsoft.com/en-us/windows-hardware/drivers/kernel/wmi-and-the-power-management-tab), [SystemParametersInfoW](https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-systemparametersinfow), [local update history](https://learn.microsoft.com/en-us/windows/win32/api/wuapi/nf-wuapi-iupdatesearcher-queryhistory).

---

### 🧠 UI Features
- ✅ Separate status badges and pending-change checkboxes; risk labels read **LOW RISK** (green), **MEDIUM RISK** (orange) and **HIGH RISK** (red)
- 🔍 Hardware detection (Intel 12+ / AMD Ryzen 5000+ / AMD X3D / NVIDIA)
- ⚠️ X3D CPU auto-detection with Game Mode guidance (not forced)
- 🔍 Status detection (APPLIED / MISSING / ALTERNATIVE / UNAVAILABLE / CHECK ERROR)
- Network throttling status handles both signed and unsigned DWORD representations of `0xFFFFFFFF`
- Numeric NTFS checks avoid language/output-format mismatches; 8.3 policy `1` is correctly recognized as globally disabled
- Multi-value settings verify every managed field; TCP checks all five configured values, and telemetry checks the DiagTrack service too
- Native command exit codes and registry/service errors are checked before reporting success
- Conflicts and reset effects appear in Details, the review before Apply and reset confirmations
- Apply/Reset compares before/after states and logs previously applied options that become inactive
- Bulk selection preserves the active priority preset; unavailable options and failed checks cannot be selected
- 🔄 Re-scan button
- 🪵 Activity log with timestamps & status codes
- 💾 Profile Save/Load (JSON format)
- 🔧 Restore Points auto-creation
- 📋 Registry backup before changes
- 🎨 Dark Mode support
- No automatic pre-selection; choose individual changes or explicitly use bulk/profile selection

---

### 📋 Profile System
- Save current tweak configuration
- Load saved profiles
- Hardware context stored (CPU, GPU, RAM, Build)
- JSON format (human-readable)
- Multiple profiles supported
- JSON numeric IDs are normalized before matching UI controls
- Conflicting priority IDs and malformed profiles are rejected before changing the selection
- Save includes applied settings and pending selections; a pending priority alternative replaces the active one in the profile

---

### ⚠️ Important Notes

> 🔴 **Reboot required** for many tweaks
> 🧠 **AMD X3D CPUs** → Keep Game Mode enabled; its Reset action disables it
> 🔒 **High-Risk tweaks** → User confirmation popup required
> 💾 **Selected backups** → Created before Apply; failed selected backups stop Apply. Restore-point creation is verified (including Windows creation-frequency limits).
> ⚡ **Competitive vs AAA** → Only one Win32Priority mode can be active: Competitive = 36 (`0x24`), AAA = 24 (`0x18`). The other mode is an alternative, not a missing setting; bulk selection preserves the active mode.
> 📊 **Verification** → Measure before/after on your system; stored configuration alone does not prove a performance gain.

`APPLIED` confirms stored configuration, not a measured FPS improvement or proof that a reboot-dependent feature is already effective. The NVMe option only checks an experimental feature override and is never automatically recommended.

HVCI OFF also writes VBS OFF. Resetting either shared security setting can invalidate the other; the UI explains this and logs status changes. Resetting the power-plan option switches to Balanced, including when the separate Ultimate Performance module's plan was active. **Reset Managed Settings** uses documented module presets, not a snapshot of your original Windows configuration; optional input/USB controls are exceptions and restore saved originals only, including custom pointer speed. Accessibility Reset can re-enable previously active assistive features. The 8.3 reset policy is per-volume (`2`).

Validation (PowerShell 7 on Windows):

```powershell
pwsh -NoProfile -STA -File .\tests\Test-GamingOptimizer.ps1
pwsh -NoProfile -STA -File .\tests\Test-GamingOptimizerLayout.ps1
pwsh -NoProfile -STA -File .\tests\Test-GamingOptimizerUsb.ps1
pwsh -NoProfile -STA -File .\tests\Test-GamingOptimizerInput.ps1
pwsh -NoProfile -File .\tests\Test-GamingOptimizerAudit.ps1
pwsh -NoProfile -File .\tests\Test-GamingOptimizerAudit.ps1 -ReadOnly
```

The legacy audit covers 29 Apply/Check/Reset lifecycles and all 812 ordered option pairs for both Apply and Reset in an isolated model. The experimental checks cover missing CEIP tasks, restoration of previously disabled tasks, partial BITS write failures, recovery of absent policy values, and memory-compression original states, invalid status reads, failed writes and Reset retries. The USB suite separately checks typed registry restoration and supported/disconnected hub behavior. The input suite checks selective accessibility flags/timings, per-user originals, explicit pointer-speed changes, localized power-plan parsing, independent AC/DC baselines across plan switches, partial failures and WPF controls. Registry writes use temporary HKCU keys; device, input and power-plan writes are simulated. Native input reads are checked without changing your preferences. These tests do not establish driver activation, OS-edition support, reboot behavior or performance gains.

Command semantics: [Microsoft fsutil behavior](https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/fsutil-behavior), [8.3 policy values](https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/fsutil-8dot3name), [powercfg](https://learn.microsoft.com/en-us/windows-hardware/design/device-experiences/powercfg-command-line-options).

---

## 🔧 Recommended Tools

<img src="https://raw.githubusercontent.com/ReAlNoMo/WindowsAcolyte/main/screenshots/11-recommended-tools.png" alt="Recommended Tools module" width="720">
> **Category:** Gaming Performance
> **Module operations:** Opens external pages; the app runs elevated and individual external tools may require elevation.

A gold warning panel labeled **EXTERNAL LINKS - LIABILITY NOTICE** appears above all recommendations in both Light and Dark modes. It explains that linked websites/downloads are third-party content, describes the limits of warranty/liability to the extent legally permitted, reminds users of destination-site privacy/usage terms and retains statutory liability and review/removal obligations. **Report a problematic link (GitHub Issues)** opens the project issue page without submitting anything automatically. Sensitive security reports should follow `SECURITY.md` instead of public issues.

Research reviewed on 2026-10-26: [Handelskammer Hamburg - link liability](https://www.handelskammer-hamburg.de/recht-steuern/wirtschaftssrecht/datenschutz-it-medien/linkhaftung-6683590), [BGH I ZR 74/14, full judgment (PDF)](https://medien-internet-und-recht.de/pdf/VT-MIR-2016-Dok-002.pdf). A notice alone does not automatically exclude liability; the implementation avoids promising this. See also `DISCLAIMER.md`.
A separate page in Gaming Performance, replacing the Gaming Optimizer's former Recommended Tools popup. Fourteen recommendation entries are grouped into six categories:

| Category | Tools |
|---|---|
| GPU & Drivers | MSI Afterburner + RTSS, NVCleanstall, [Radeon Software Slimmer](https://github.com/GSDragoon/RadeonSoftwareSlimmer/releases/tag/1.13.0), DDU |
| CPU & RAM | Process Lasso, ISLC |
| Monitor & Mouse | Dual Monitor Tools, Custom Resolution Utility (CRU) |
| Diagnostics | LatencyMon, TimerTool, InSpectre |
| Audio | Equalizer APO + Peace |
| Windows Utilities | Chris Titus Tech Windows Utility (WinUtil), O&O ShutUp10 |

Each card explains purpose, when to use it, limitations and links to the official publisher page for documentation/downloads. Links open the browser; the page does not install or execute tools.

- Dual Monitor Tools: configure Cursor > Sticky for edge resistance or a lock/unlock hotkey to keep the cursor on the game monitor, including game menus.
- LatencyMon: investigate DPC/ISR and pagefault latency; readings are diagnostic clues, not an end-to-end input-lag measurement.
- CRU: advanced display timings and EDID overrides; export the original configuration and review recovery instructions first.
- WinUtil: review individual system changes and avoid overlapping WindowsAcolyte tweaks.
- Equalizer APO + Peace: EQ processing plus a graphical interface and presets. Install Equalizer APO and configure the audio device first, then Peace; follow the project's restart instructions. ASIO/WASAPI exclusive mode bypasses the processing. Use preamp headroom to avoid clipping. Official project sources checked on 2026-10-26: [Equalizer APO](https://sourceforge.net/projects/equalizerapo/), [installation/configuration documentation](https://sourceforge.net/p/equalizerapo/wiki/Documentation/), [Peace](https://sourceforge.net/projects/peace-equalizer-apo-extension/).
- Existing recommendations are task-specific: no blanket FPS claims, routine DDU requirement or recommendation to disable security mitigations.

Sources reviewed on 2026-10-26: [MSI](https://www.msi.com/Landing/afterburner/afterburner), [Wagnardsoft DDU](https://www.wagnardsoft.com/display-driver-uninstaller-ddu), [ISLC](https://www.wagnardsoft.com/intelligent-standby-list-cleaner-islc), [Bitsum](https://bitsum.com/), [Dual Monitor Tools](https://dualmonitortool.sourceforge.net/dmt_cursor.html), [CRU](https://www.monitortests.com/forum/Thread-Custom-Resolution-Utility-CRU), [LatencyMon](https://www.resplendence.com/latencymon), [TimerTool](https://github.com/tebjan/TimerTool), [InSpectre](https://www.grc.com/inspectre.htm), [WinUtil](https://winutil.christitus.com/), [O&O](https://www.oo-software.com/en/shutup10). The [NVCleanstall publisher page](https://www.techpowerup.com/nvcleanstall/) could not be fetched during review; the retained link and description are marked accordingly on the page.

---

## ⚡ 6. Ultimate Performance Power Plan
> **Category:** Gaming Performance
> **Admin:** ⚠️ Yes

<img src="https://raw.githubusercontent.com/ReAlNoMo/WindowsAcolyte/main/screenshots/10-ultimate-performance-power-plan.png" alt="10-ultimate-performance-power-plan" width="720">


### ✔ What it does
- Creates a dedicated **WindowsAcolyte Ultimate Performance** power plan from the Windows Ultimate Performance template
- Activates the plan and applies maximum-performance AC/DC settings
- Keeps monitors awake forever (`Turn off display after = Never`)
- Disables sleep, hibernate, hybrid sleep, and hard-disk idle timers
- Sets CPU minimum and maximum processor state to 100%
- Applies aggressive CPU boost, maximum boost policy, performance-first EPP, and core parking disablement where Windows exposes those settings
- Disables PCIe Link State Power Management, USB selective suspend, and wireless adapter power saving
- Sets video playback to quality/performance mode
- Shows the exact `powercfg` subgroup, setting, AC/DC value, and effect before applying
- Includes Recheck, Apply, Set Balanced, and Activity Log actions
- Skips unsupported hardware-specific settings safely and logs them as warnings

⚠️ **Important**
> This profile is built for maximum responsiveness, not battery life. Expect higher idle power use, heat, and fan activity.

---

## 🐧 7. Linux ISO Downloader
> **Category:** Downloader
> **Module operations:** No additional administrator requirement; the app runs elevated.

<img src="https://raw.githubusercontent.com/ReAlNoMo/WindowsAcolyte/main/screenshots/06-linux-iso-downloader.png" alt="06-linux-iso-downloader" width="720">


### ✔ What it does
- Download latest ISOs from official sources
- Parallel downloads (1–5 concurrent)
- Parent/child distro selection (main distro = all variants, sub-option = single variant)
- Preset buttons for All, Server, Desktop, Gaming, and Clear All
- Separate live progress row for every selected ISO
- No automatic checksum verification; compare the downloaded ISO with a checksum from the distribution's official source using Hash Verifier
- Auto mirror fallback
- A new attempt starts a fresh download; interrupted downloads are not resumed
- Background processing via ConcurrentQueue + DispatcherTimer

---

### 📦 Supported Distributions

| Distro | Variants | Default | Source |
|--------|----------|---------|--------|
| Ubuntu | Desktop (Consumer), Server | ✅ Both | ubuntu.com |
| Debian | Netinst (Server), Live Desktop | ✅ Both | debian.org |
| Fedora | Workstation (Consumer), Server | ✅ Both | fedoraproject.org |
| Arch Linux | Installer ISO | ✅ | archlinux.org |
| CachyOS | Desktop, Handheld (Gaming) | ❌ Opt-in | [CachyOS downloads](https://cachyos.org/download/) |
| Nobara | Steam-HTPC, Steam-Handheld (Gaming) | ❌ Opt-in | [Nobara downloads](https://nobaraproject.org/download.html) |
| Pop!_OS | Desktop NVIDIA, Desktop Intel/AMD | ❌ Opt-in | pop-os.org |
| Bazzite | KDE Desktop (AMD/Intel, NVIDIA GTX 16/RTX, NVIDIA Legacy); Steam Gaming Mode (AMD/Intel Arc, NVIDIA Beta) | ❌ Opt-in | [Bazzite image picker](https://bazzite.gg/) |

> Clicking a main distro selects or clears all of its variants. Selecting only a sub-option downloads only that specific ISO. All selects every edition. Server, Desktop, and Gaming each replace the selection with the editions visible in that section. Clear All deselects every edition. For Bazzite, use the image picker to confirm compatibility with your hardware.

---

### ✨ Features
- Overall progress bar plus one persistent progress row per selected ISO
- Speed indicator (MB/s) and ETA
- Queued/running/done/failed/cancelled state per ISO
- Activity log dynamically resizes under the progress area
- Retries and mirror fallback start a fresh download
- Activity log
- Mirror failover
- Parallel download control

📁 **Default Output** (Auto-Detected)
```
C:\Users\[CurrentUser]\Downloads\ISOs
```

> ℹ️ Automatically detects the current Windows user — no hardcoded paths

---

## 🦠 8. AV Scanner Downloader
> **Category:** Downloader
> **Module operations:** No additional administrator requirement; the app runs elevated.

<img src="https://raw.githubusercontent.com/ReAlNoMo/WindowsAcolyte/main/screenshots/07-av-scanner-downloader.png" alt="07-av-scanner-downloader" width="720">


### ✔ What it does
- Download portable AV scanner tools from official vendor servers
- Parallel downloads (1–4 concurrent)
- Background processing via RunspacePool
- Per-file progress tracking with speed and ETA
- Checks minimum file size and the executable MZ header; it does not verify checksums or digital signatures
- Live queue-based UI updates

---

### 📦 Supported Scanners

| Scanner | Vendor | Automatic checksum or signature verification |
|---------|--------|-----------------------------------------------|
| EEK | Emsisoft | No |
| KVRT | Kaspersky | No |
| AdwCleaner | Malwarebytes | No |
| HouseCall | Trend Micro | No |

Verify each download against an official publisher checksum or a trusted publisher signature before running it. The MZ header and file-size checks alone do not establish authenticity or integrity.

---

### ✨ Features
- Per-file speed indicator (MB/s)
- ETA calculation
- Overall progress + file count
- Activity log
- Download coordination
- ConcurrentQueue architecture

📁 **Default Output** (Auto-Detected)
```
C:\Users\[CurrentUser]\Downloads\AVScanners
```

> ℹ️ Automatically detects the current Windows user — portable & flexible

---

### 🏗️ Architecture
- **Orchestrator Pattern**: Isolated RunspacePool per download batch
- **Thread Safety**: ConcurrentQueue for cross-runspace communication
- **UI Updates**: DispatcherTimer-based polling (no blocking)
- **Cancellation**: System.Threading.CancellationToken support

💡 **Use case**
> Bulk download of portable security tools for offline scanning

---

## 🖥️ 9. WindowsAcolyte Desktop Shortcut Creator
> **Category:** Windows Tools
> **Module operations:** No additional administrator requirement; the app runs elevated.

<img src="https://raw.githubusercontent.com/ReAlNoMo/WindowsAcolyte/main/screenshots/08-desktop-shortcut-creator.png" alt="08-desktop-shortcut-creator" width="720">


### ✔ What it does
- Creates WindowsAcolyte shortcuts on the current user's Desktop
- WA stands for WindowsAcolyte. Install shortcuts create or update the permanent local installation. Online shortcuts run a verified temporary copy. GitHub and Website identify the starter source.
- Uses English shortcut names:
  - `WA Install GitHub.lnk`
  - `WA Install Website.lnk`
  - `WA Online GitHub.lnk`
  - `WA Online Website.lnk`
- GitHub and Website each offer an Install and an Online shortcut. The domain currently redirects to the GitHub starter; both sources use GitHub for the version check and pinned application files. Online sessions wait for the elevated app to exit before cleanup; logs, profiles and backups are retained.
- Uses the stable Windows PowerShell host. Each new shortcut downloads and executes its selected online starter, which resolves PowerShell 7 (`pwsh.exe`) at launch; the shortcut does not depend on a versioned Store executable path.
- **Mandatory online check on every shortcut launch:** resolve GitHub `main`, verify all managed local files against the commit's Git blob hashes, and download only missing/changed files from that same immutable commit.
- Downloads are staged and checked for integrity and PowerShell 7 syntax before application (the starter also remains compatible with its Windows PowerShell host). Apply failures roll back earlier writes; incomplete rollback blocks startup and retains recovery files.
- Offline, API-rate-limit, integrity or update errors show a visible error and **block app startup**. There is no silent offline fallback. Internet access is required for shortcut launch.
- Both `README.md` and `docs/README.md` are managed application documentation. Successful cache updates record the exact commit and UTC check time in `%LOCALAPPDATA%\WindowsAcolyte\.installed-release.json`. Logs, gaming profiles and backups are kept. Untracked custom modules stay in the cache and are excluded from the protected runtime. Previously tracked application files removed upstream are removed locally.
- A per-installation file lock blocks overlapping updates. `Start-WindowsAcolyte.ps1 -UpdateOnly` performs the same online update without launching the app. Existing `-OnlineInstaller` links use this same update flow.
- Uses the dedicated transparent shortcut icon with a thin white outline from `logo/Windows_Acolyte_Shortcut_Icon_v6.ico`
- Logs created shortcut paths; if no custom icon is found, a Windows icon is used.

💡 **Use case**
> Recreate WindowsAcolyte Desktop launch shortcuts directly from the app.

---

## 🧯 10. Rescue ISO Downloader
> **Category:** Downloader
> **Module operations:** No additional administrator requirement; the app runs elevated.

<img src="https://raw.githubusercontent.com/ReAlNoMo/WindowsAcolyte/main/screenshots/09-rescue-iso-downloader.png" alt="09-rescue-iso-downloader" width="720">


### ✔ What it does
- Downloads current rescue, partitioning, cloning, malware cleanup, RAM test, wipe, and boot repair images
- Keeps stable local filenames like `systemrescue-latest-amd64.iso`
- Removes older matching files after the new ISO is in place
- Supports parallel downloads with one progress row per selected tool
- Extracts ISO files from upstream ZIP packages where required (`Memtest86+`, `Super Grub2 Disk`)
- Uses official project pages, GitHub Releases, SourceForge project pages, and vendor latest URLs

### 📦 Supported Rescue Tools

| Tool | Purpose | Source |
|------|---------|--------|
| SystemRescue | Data rescue and system recovery | system-rescue.org / SourceForge |
| GParted Live | Partitioning | SourceForge |
| Rescuezilla | Backup, restore, clone | GitHub Releases |
| Clonezilla Live | Disk and partition cloning | SourceForge |
| Hiren's BootCD PE | Windows PE repair toolkit | hirensbootcd.org |
| Kaspersky Rescue Disk | Offline malware cleanup | Kaspersky latest URL |
| Avira Rescue System | Offline malware cleanup | Avira latest URL |
| Memtest86+ | RAM testing | memtest.org |
| ShredOS | Secure disk wiping | GitHub Releases |
| Super Grub2 Disk | Boot repair | SourceForge |

📁 **Default Output** (Auto-Detected)
```
C:\Users\[CurrentUser]\Downloads\RescueISOs
```

> ℹ️ If placing the new ISO fails, existing matching ISOs are kept.

---

## 🔗 11. Shortcut Arrow Visibility
> **Category:** Windows Tools
> **Admin:** Required

<img src="https://raw.githubusercontent.com/ReAlNoMo/WindowsAcolyte/main/screenshots/12-shortcut-arrow-visibility.png" alt="12-shortcut-arrow-visibility" width="720">

Hides the small shortcut-arrow overlay while retaining each shortcut's icon, target and `.lnk` behavior.

- Checks the native registry view at `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Shell Icons` and value `29` before making changes.
- **Hide Arrows** creates the key if needed and sets `29` as `REG_SZ`, pointing to `%ProgramData%\WindowsAcolyte\ShortcutArrowOverlay\transparent-arrow.ico,0`.
- Generates a genuine transparent ICO with 16, 24, 32, 48, 64, 128 and 256 px frames; validates it and repairs missing/corrupt managed assets. It does not use an undocumented blank DLL resource index or remove `IsShortcut`.
- Stores the original value, existence and data type in an administrator-protected `original-29.json`. Repeated Apply never replaces that baseline.
- **Restore Previous Setting** reinstates the original value/type. If `29` was originally absent, only that value is removed; the key and unrelated entries are preserved. Restore refuses to overwrite a later external customization.
- Both actions confirm before modifying settings and restarting the current user's desktop Explorer process. Finish file copy/move operations first; Explorer windows may close. Other users' sessions are not restarted.
- **Recheck** reports the stored configuration and asset integrity. **Restart Explorer** allows an explicit refresh/retry without a registry change.

The registry setting is system-wide; other signed-in users need their own Explorer restart or sign-out/in. A configured value is not proof of the visual result: Windows builds, policies and icon caching can affect the overlay. If necessary, sign out/in. No icon-cache databases are deleted. If restart verification fails after Apply, the saved setting remains and the log explains the next step.

Assets and backup live outside the installation directory so app updates cannot remove the referenced icon. After Restore, the previous backup is archived as `restored-29-*.json`; a future Apply captures a fresh baseline. Do not delete the managed ICO while value `29` references it.

Validation:

```powershell
pwsh -NoProfile -STA -File .\tests\Test-ShortcutArrowVisibility.ps1
```

Tests use a temporary HKCU key and temporary files, verify typed backup/restore and all ICO frames, load the actual WPF view, and simulate restart orchestration. They do not change the real HKLM value or restart your desktop. APIs: [explicit registry views](https://learn.microsoft.com/en-us/dotnet/api/microsoft.win32.registrykey.openbasekey), [desktop shell identification](https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-getshellwindow).

---

# 🛠️ Installation (Manual)

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -STA -File .\Start-WindowsAcolyte.ps1
```

📁 Install location:
```
%LOCALAPPDATA%\WindowsAcolyte
```

---

# 🧹 Uninstall

If Shortcut Arrow Visibility was applied, use **Restore Previous Setting** before uninstalling to restore the original overlay. Removing the app alone intentionally leaves the ProgramData icon/backup intact so a still-configured `29` does not reference a deleted file.

If optional Gaming Optimizer input/USB settings were changed through the app, use their **Reset** buttons before uninstalling when you want the original preferences back, including **Reset Speed** for custom pointer speed. The CEIP, BITS and memory-compression experiments also have Reset buttons for their saved original states. Restore display settings directly in Windows. Uninstalling does not restore system settings or remove protected ProgramData baselines. Reconnect missing hubs and restore missing power plans before completing Reset; user preferences must be restored from the original Windows account.

```powershell
Remove-Item "$env:LOCALAPPDATA\WindowsAcolyte" -Recurse -Force
```

Remove the WindowsAcolyte desktop shortcuts you created, if no longer needed. The current installer does not add an entry to `$PROFILE`; inspect your profile only if you previously added one yourself. Profiles, logs, backups and protected ProgramData recovery files are not all removed by deleting the app directory.

---

# 🧩 Custom Modules

📄 File naming:
```
modules/NN-Name.ps1
```

### 🧠 Template

```powershell
Register-PowerToolsModule `
    -Id "custom-id" `
    -Name "Custom Module" `
    -Description "What it does" `
    -Category "Category" `
    -RequiresAdmin $false `
    -Show { }
```

### ✔ Best Practices
- Inline XAML only
- Logging with timestamps + status codes
- Try/Catch everywhere
- Use dynamic theme brushes (`$Global:PTS_Brush`)
- Background processing for long tasks
- ConcurrentQueue for thread-safe communication

---

# 🧯 Troubleshooting

| Problem | Solution |
|--------|---------|
| PowerShell 7 missing | The current starter offers installation and continues startup after successful setup and Windows administrator approval. If using an older installed starter, rerun a current Quick Start command. |
| Command not found | Restart terminal |
| ExecutionPolicy error | Use the documented per-process `-ExecutionPolicy Bypass` starter command; check organizational policy if it still fails. |
| Modules missing | Check `/modules` folder |
| Gaming tweaks missing | Run as Admin |
| Logo color wrong | Toggle dark mode |
| ISO path invalid | Uses auto-detected `Downloads\ISOs` folder |
| Browser buttons greyed out | Browser or Sandboxie-Plus not installed |

---

# 🧩 Compatibility

| Component | Requirement |
|----------|------------|
| PowerShell | 7.0+ |
| Windows | 10 / 11 |
| WPF | Required |
| Display | 1024×600+ |
| Download modules | .NET HttpClient (built-in) |

---

# 📋 Version History

## v2.1.19 (Current) - 2026-12-26
- Offer Yes/No installation of missing PowerShell 7 from the current starter session using the latest official Microsoft-signed 7.6 LTS MSI for the Windows architecture, then automatically continue the selected start mode after successful verification.
- Stage and validate the installer in an administrator-protected directory, serialize setup, handle cancellation/errors and verify the installed executable.
- Compress the in-memory UAC runner to stay within Windows command-line limits. Use one supported PowerShell discovery path and report specific startup failures.

## v2.1.18 - 2026-12-21
- Add optional memory compression under Memory with an orange experimental suffix, MMAgent status checks, original-state backup and Reset.
- Keep the new setting excluded from bulk selection and validate failure recovery in isolated tests.

## v2.1.17 - 2026-12-21
- Align Linux ISO selection presets with the three visible edition groups and add Clear All.

## v2.1.16 - 2026-12-21
- Add Radeon Software Slimmer 1.13.0 to Recommended Tools under GPU & Drivers.

## v2.1.15 - 2026-12-21
- Add Nobara Steam-HTPC, Nobara Steam-Handheld, and CachyOS Handheld to Linux Gaming Distros.

## v2.1.14 - 2026-12-21
- Add official Bazzite KDE images and a separate Linux Gaming Distros section for Steam Gaming Mode.

## v2.1.13 - 2026-12-21
- Group CEIP under Privacy and BITS under Network. Mark experimental settings with a full orange suffix and highlight hovered rows in both themes.
- Apply matching vertical and horizontal scrollbars across app-owned WPF views and dialogs.

## v2.1.12 - 2026-12-21
- Add Select all and separate low, medium and high risk bulk selections. Keep the complete color-coded risk labels readable beside Details and Reset.
- Add experimental CEIP task and BITS bandwidth options with original-state Reset and a guided fixed-refresh experiment in Windows Display settings.
- Mark the existing MMCSS responsiveness option as requiring a restart.

## v2.1.11 - 2026-12-21
- Show all Gaming Optimizer tweaks in a single grouped list with compact rows and persistent command buttons.
- Deselect documented HVCI/VBS conflicts from the FACEIT or VALORANT selection.

## v2.1.9 (Previous) - 2026-11-18
- Keep Gaming Optimizer Tools & backup permanently visible without an expander; retain the backup shortcut as a focus action.

## v2.1.8 (Previous) - 2026-11-18
- Keep Gaming Optimizer PC details and a three-line activity log visible, separate profile commands visually, color all risk labels, enlarge configuration status and place Details/Reset side by side.

## v2.1.7 (Previous) - 2026-11-18
- Frame the logo on all four sides, default to Dark mode on every launch and activate/focus the main window once after its first render.

## v2.1.6 (Previous) - 2026-11-18
- Replace the long Gaming Optimizer cards with eight categories, compact rows, global search, status filtering and a persistent Selected view.
- Add adaptive details, collapsed auxiliary tools, a fixed action bar and a review before applying. Preserve all 35 configuration operations, risk gates, profiles and optional input/USB baselines; start with no automatic selections.
- Cover navigation, hidden selections, empty results, responsive details, review cancellation and shell viewport scrolling in isolated WPF tests.

## v2.1.5 (Previous) - 2026-11-18
- Remove the overlay's cross-thread native owner, which blocked display while Explorer View Normalizer was building its real view. Preserve app-relative position/order, non-activation, modal dialog precedence and minimize/restore behavior explicitly.
- Add a non-pumping CPU regression and real Explorer module-load tests for both normal and modal shell windows. Sleep-only tests did not reproduce this failure.

## v2.1.4 (Previous) - 2026-11-18
- Add a shared delayed Processing... overlay for module loading, synchronous UI actions and registered background jobs, with an independent WPF dispatcher, overlapping scopes, theme support and cancellation forwarding.
- Yield to owned dialogs and retain processing through confirmation dialogs, queued UI completion and module-load errors.

## v2.1.3 (Previous) - 2026-11-18
- Repair grouping in dynamically discovered folder-type defaults and existing Explorer/modern/legacy file-dialog views; preserve saved columns and report stored conflicts.
- Add typed current-user view backups and confirmed restore, background operations, and selected-only apply. Document special-view, in-memory cache and Windows-upgrade limits.

## v2.1.2 (Previous) - 2026-11-09
- Launch elevated from a protected, commit-verified copy. Keep local installation files as a per-user cache.
- Preserve older rescue ISOs when replacement fails, verify power-plan activation, quote Sandboxie browser paths, and restart only the current user's Explorer shell.

## v2.1.1 (Previous) - 2026-11-09
- Correct downloader verification claims and the Linux downloader description; checksum and signature verification remains a separate user action.
- Clarify module elevation and Explorer restart behavior.

## v2.1 (Previous) - 2026-11-09
- Align Light and Dark themes and the hardware report with the navy and gold logo, with accessible contrast and clearly labeled status colors.
- Keep open views and selections when switching themes.

## v2.0.3 (Previous) - 2026-11-09
- Rename shortcut sources to GitHub and Website for clearer desktop labels.

## v2.0.2 (Previous) - 2026-11-09
- Give the desktop icon a transparent exterior and a thin white edge for visibility on dark or light wallpaper.

## v2.0.1 (Previous) - 2026-11-09
- Replace the sidebar wordmark and desktop icon with the new blue-and-gold artwork; use a pure-white icon background and dedicated multiresolution ICO.

## v2.0 (Previous) - 2026-11-09
- Add distinct permanent installation and verified temporary online sessions through GitHub or windowsacolyte.de.
- Wait for the elevated app to exit before cleaning the temporary session; preserve profiles, backups and logs.

## v1.9.2 (Previous) - 2026-11-09
- Shorten the four desktop shortcut names to WA Local Start, WA Local Installer, WA Online Start and WA Online Installer. WA stands for WindowsAcolyte.

## v1.9.1 (Previous) - 2026-11-09
- Clarify Local/GitHub and Online/windowsacolyte.de in all four shortcut labels and generated filenames. Existing shortcuts remain valid.

## v1.9 (Previous) - 2026-11-09
- Add selectable windowsacolyte.de Start and Installer desktop shortcuts and document domain and GitHub PowerShell entry points.
- Rename the shortcut module to WindowsAcolyte Desktop Shortcut Creator.

## v1.8 (Previous) - 2026-10-26
- Gaming Optimizer: status-first cards for all 35 options, plain-English and technical summaries/details, separate risk/effect/restart labels and wrapping selection controls.
- Replace speculative FPS totals with a factual selection overview; retain all configuration operations, presets, optional controls and saved-state restore rules.
- Add isolated layout/detail tests at narrow/wide widths in both themes; expand the pointer-speed and local-update explanations.

## v1.7.5 (Previous) - 2026-10-26
- Refine the shield and pane outlines and render the sidebar brand with WPF vector shapes and native text for sharp display at small sizes.

## v1.7.4 (Previous) - 2026-10-26
- Add a gold shield outline and white outlines around the four gold panes to improve small-icon separation; regenerate PNG/ICO assets and use a new shortcut icon path.

## v1.7.3 (Previous) - 2026-10-26
- Recommended Tools: add Audio > Equalizer APO + Peace with separate official project links, installation order and system-effect compatibility notes.

## v1.7.2 (Previous) - 2026-10-26
- Recommended Tools: translate the external-link disclaimer, accessibility label and report button into English; retain warning colors and statutory liability qualifications.
- Replace the logo and app/shortcut icons with the compact blue-and-gold shield; include scalable SVG sources.
- Use a versioned shortcut-icon path so Windows does not reuse the old cached icon for newly created links.

## v1.7.1 (Previous) - 2026-10-26
- Recommended Tools: prominent German external-link disclaimer above the tool list, with a warning symbol, gold border, theme-aware colors and a link-report button.
- Clarifies publisher responsibility, external privacy/download conditions and statutory liability limits; does not claim a blanket legal exemption.

## v1.7 (Previous) - 2026-10-26
- Twelve modules, including the separate **Gaming Performance > Recommended Tools** page with categorized publisher links.
- Mandatory online update check before shortcut launch; commit-pinned downloads, Git blob integrity checks, PowerShell syntax validation, staging and rollback.
- Missing/modified local files are repaired; online or update failures visibly block app startup.
- Main README and detailed project overview are synchronized to the local installation.
- App version, README current version, security support policy and disclaimer version aligned to 1.7.

## v1.6 (Previous)
- ✅ 11 modules available
- ✅ Shortcut Arrow Visibility: precheck, transparent multi-size ICO, typed original-value backup/restore and current-session Explorer restart
- ✅ Ultimate Performance Power Plan: creates a dedicated WindowsAcolyte power plan, activates it, disables monitor standby/sleep/disk idle, and enforces maximum CPU/PCIe/USB/WLAN performance settings
- ✅ Rescue ISO Downloader: latest rescue/partition/cloning/malware/memory/wipe/boot images with replacement cleanup
- ✅ Dynamic Light/Dark theme (all 50+ colors)
- ✅ Logo updated to `logo/Windows_Acolyte_Logo.png`
- ✅ Windows icon generated from the logo as `logo/Windows_Acolyte_Icon.ico`
- ✅ Desktop shortcut icon uses a transparent background and white outline via `logo/Windows_Acolyte_Shortcut_Icon_v6.ico`
- ✅ Theme colors aligned with the logo palette
- ✅ Explorer View Normalizer: checkbox UI, grouped state view, apply/revert, auto-recheck, small desktop icons
- ✅ Linux ISO Downloader: distro variant selection, All/Only Server/Only Desktop presets, and one progress row per ISO
- ✅ Active operation guard: downloads/hash/report jobs survive theme changes and warn before module switches or app close
- ✅ Desktop Shortcut Creator: local start and online installer links from Windows Tools
- ✅ Desktop shortcuts use a stable Windows PowerShell host and resolve PowerShell 7 dynamically at launch, avoiding versioned Microsoft Store executable paths
- ✅ Shortcut launch paths cleaned up without `-NoExit`
- ✅ Gaming Optimizer: 38 selectable options, profiles, optional input/USB controls, experimental CEIP, BITS and memory-compression settings, guided fixed refresh, pointer speed and local Windows Update status
- ✅ AV Scanner: RunspacePool orchestration
- ✅ All modules use PTS_Brush theming
- ✅ Background processing via DispatcherTimer
- ✅ ConcurrentQueue for thread-safe communication
- ✅ Window starts maximized

---

# ⚠️ Disclaimer

> 🚨 **Use at your own risk**

This software is provided **"as is"**, without any warranties of any kind, express or implied, including but not limited to functionality, reliability, security, or compatibility.

By using this software, you agree that:
- All actions are performed **at your own risk**
- System-level modifications (registry, performance tweaks, etc.) may cause issues
- You are responsible for **backups and system protection**

To the fullest extent permitted by law, the author shall **not be liable for any damages**, including but not limited to data loss, system instability, hardware damage, security vulnerabilities, or indirect/consequential damages.

💡 **Recommendation:** Test in a VM or secondary system before applying changes.

---

# 📜 License
MIT

---

# 👤 Author
**ReAlNoMo**
Version 2.1.19 • December 2026

---

## 🔗 Repository
https://github.com/ReAlNoMo/WindowsAcolyte

## Developer and operator reference

See [the detailed project overview](docs/README.md) for architecture, all twelve modules, CLI options, persistence paths, automated test commands and release verification. Screenshots illustrate the UI, may show an earlier version and have device-specific details obscured; the source and current-version text define the shipped version.

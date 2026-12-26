# WindowsAcolyte - Project Overview

Current version: `v2.1.19` (2026-12-26).

This overview accompanies the [main README](https://github.com/ReAlNoMo/WindowsAcolyte/blob/main/README.md). Paths below are relative to the Git repository root. The local workspace also keeps a matching copy of this overview one directory above the checkout.

## Overview

WindowsAcolyte is a Windows PowerShell 7 + WPF desktop toolkit for administration, diagnostics, controlled system tuning and downloads. The shell loads twelve release modules. The starter requests administrator approval before it runs the verified app copy. Module metadata describes which operations require administrator rights.

## Features and modules

| Module | Category | Purpose |
|---|---|---|
| Hash Verifier | Security | File hashes and expected-hash comparison |
| Explorer View Normalizer | Windows Tools | Discover folder templates, repair saved Explorer/dialog grouping, conflict readback, selected-only apply, view backups/restore, optional small desktop icons |
| Hardware Inventory | Diagnostics | CIM/WMI inventory and desktop HTML report |
| Sandboxie Browser Launcher | Security | Detect browsers and Sandboxie, start supported browsers sandboxed |
| Windows 11 Gaming Optimizer | Gaming Performance | One grouped list of 38 compact rows with always-visible actions, search navigation, FACEIT/VALORANT deselection, profiles and pre-Apply review |
| Linux ISO Downloader | Downloader | Desktop, server and gaming groups (including Bazzite, CachyOS Handheld and Nobara Steam editions), group presets and Clear All, per-ISO progress, parallel downloads and fallback |
| AV Scanner Downloader | Downloader | Portable scanner downloads, source checks and progress |
| WindowsAcolyte Desktop Shortcut Creator | Windows Tools | Create Install or Online shortcuts using either the GitHub or Website starter |
| Rescue ISO Downloader | Downloader | Recovery, partitioning, cloning, malware, memory-test, wiping and boot-repair images |
| Ultimate Performance Power Plan | Gaming Performance | Dedicated plan and explicit AC/DC processor, display and device settings |
| Shortcut Arrow Visibility | Windows Tools | Overlay precheck, typed original-state backup, transparent ICO and restore |
| Recommended Tools | Gaming Performance | Fourteen entries across six categories, including [Radeon Software Slimmer 1.13.0](https://github.com/GSDragoon/RadeonSoftwareSlimmer/releases/tag/1.13.0) under GPU & Drivers and separate project links for Equalizer APO and Peace |

The Linux ISO downloader does not verify checksums or resume interrupted downloads. The AV scanner downloader checks the file size and MZ executable header, not a checksum or publisher signature. Verify downloads independently using official publisher checksums or signatures before use.

The Gaming Optimizer shows PC details, grouped command buttons and a three-line activity log. Search jumps within the full list. Details open separately and Reset stays visible, disabled when unavailable. The FACEIT and VALORANT buttons remove pending memory-integrity and VBS disable tweaks. Select all and the three risk buttons select eligible standard settings. Optional CEIP, BITS and memory-compression experiments appear under Privacy, Network and Memory, respectively, and retain their original states for Reset. Memory compression uses the MMAgent cmdlets and reads back the MemoryCompression flag. Experimental settings use an orange suffix, and pointer hover highlights the full row. The fixed-refresh experiment opens a guide and Windows Display settings for manual selection and restoration.

The shell uses logo-aligned navy/gold Light and Dark themes with tonal backgrounds and labeled green/red status colors. Each launch starts in Dark mode, with a full logo frame and a one-time request to bring the rendered main window to the foreground and give it keyboard focus. App-owned WPF scrollbars follow both themes, including on the Gaming Optimizer detail and review dialogs. Windows file pickers retain their system appearance. Switching themes preserves the open view and selections; the hardware HTML report follows the same palette. The shell also supports category tiles, JSONL exception logging and an active-operation guard for downloads/hash/report work during theme changes, navigation and app close. Documentation screenshots may show an earlier version.

The shared **Processing...** overlay appears after about 200 ms for module loading, synchronous button/toggle/menu/selection events and registered background tasks. Its independent STA dispatcher uses a non-activating peer window without a native owner on the main UI thread; that owner link could block display during real synchronous module builds. Client bounds and app-relative Z order are synchronized explicitly. Minimizing hides the overlay and owned modal dialogs take precedence. The ring remains animated during legacy synchronous hardware/status checks; it does not make the underlying work asynchronous or faster. Overlapping operation IDs hold the overlay until the final completion and queued UI work; cancellable jobs forward Cancel/Escape to their existing callback on the main dispatcher. Module-owned WPF controls stay on their original thread.

## Tech stack and architecture

- App: PowerShell 7+, WPF (`PresentationFramework`, `PresentationCore`, `WindowsBase`) and Windows APIs.
- Starter: Windows PowerShell 5.1 or PowerShell 7; Windows Forms provides visible update status and failure messages.
- Long-running modules: runspaces/runspace pools, `ConcurrentQueue` and WPF `DispatcherTimer` polling.
- System integration: Registry APIs/providers, CIM/WMI, native input APIs and `powercfg`.
- No package-manager dependencies, `.env`, database, web server or separate build step are required.

Checked startup sequence

1. All four current desktop shortcuts retrieve the starter from GitHub or the Website. The installed starter is a separate entry point.
2. Install mode resolves GitHub `main`, validates and updates the per-user cache, and records the commit in `.installed-release.json`. The cache lock and rollback cover this update. Update-only stops here.
3. The starter requests elevation for a Windows PowerShell runner held in memory. Online mode resolves GitHub `main` in the runner and skips the cache update.
4. The runner creates a temporary directory under Program Files with access limited to Administrators and SYSTEM. It accepts cached content only after verifying the copied bytes against the pinned tree. It downloads other managed files from that commit and checks their hashes and PowerShell syntax.
5. The runner starts the verified app with a system-wide PowerShell 7 installation or the official Store package. The app loads release modules from the protected copy. The runner waits for the app before cleanup.

The checked startup path requires internet access. Direct checkout execution requires an administrator PowerShell 7 session and `-Development`.

Each module calls `Register-PowerToolsModule` with an ID, name, description, category, administrator metadata and a `-Show` scriptblock returning the WPF view. Module source filenames are discovered automatically; no static module list needs editing.

## Project structure

```text
WindowsAcolyte.ps1              App shell, themes, navigation, logging
Start-WindowsAcolyte.ps1        Online update gate and local startup
README.md                      User guide and version history
docs/README.md                 This architecture/operator overview
modules/                       Twelve tool modules (01-12), plus shared 00-ProcessingOverlay.ps1 service
tests/                         Fourteen standalone PowerShell test scripts
logo/                          Logo and app/shortcut ICO assets
screenshots/                   README illustrations, not installed
.github/ISSUE_TEMPLATE/        GitHub issue templates
CONTRIBUTING.md                 Contribution conventions and completion checks
SECURITY.md / DISCLAIMER.md    Security policy and operating risks
LICENSE / CODE_OF_CONDUCT.md   License and community rules
pull_request_template.md        Pull request guidance
```

The installer name used in older documentation, `install.ps1`, is no longer present. `Start-WindowsAcolyte.ps1` installs/repairs/updates the app and then starts it.

## Installation and CLI

Run installation and update-only commands from a regular PowerShell window. The starter reuses a working system-wide PowerShell 7 or official Store package. If missing, a Yes/No dialog offers to install the latest available Microsoft-signed PowerShell 7.6 LTS MSI for the Windows architecture (x64, ARM64 or x86). After Yes, Windows requests administrator approval; the installer is downloaded into a protected directory, signature-checked, awaited and cleaned up. Setup is serialized across concurrent starts. The executable is verified through its full path before startup continues, including after MSI code 3010 (restart required). Declining the offer, failed validation, denied elevation, unavailable packages or installer errors block startup with a specific message. After successful setup, the originally selected local or Online start continues automatically from the same starter session. PowerShell is installed system-wide and persists for Online sessions as well. The MSI source is the official PowerShell GitHub release; 7.6 LTS is selected because PowerShell 7.7 no longer provides MSI packages.

```powershell
irm https://windowsacolyte.de | iex

# Alternative: GitHub
irm "https://raw.githubusercontent.com/ReAlNoMo/WindowsAcolyte/main/Start-WindowsAcolyte.ps1" | iex
```

From the repository root, run the checked starter to install or update and launch the verified app.

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -STA -File .\Start-WindowsAcolyte.ps1
```

To start an **existing local installation**, run its installed starter. It checks GitHub, updates the per-user cache and starts a protected copy.

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -STA -File "$env:LOCALAPPDATA\WindowsAcolyte\Start-WindowsAcolyte.ps1"
```

Start a verified temporary session from either source:

```powershell
& ([scriptblock]::Create((irm https://windowsacolyte.de))) -OnlineRun
& ([scriptblock]::Create((irm https://raw.githubusercontent.com/ReAlNoMo/WindowsAcolyte/main/Start-WindowsAcolyte.ps1))) -OnlineRun
```

The temporary session uses a protected directory under Program Files and leaves the per-user installation intact. The runner waits for the elevated app before cleanup. Profiles, backups and logs use persistent locations. A cleanup failure, detected reparse point or abrupt termination can leave the directory behind.

Perform the identical online check/update without launching the app:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -STA -File "$env:LOCALAPPDATA\WindowsAcolyte\Start-WindowsAcolyte.ps1" -UpdateOnly
```

`-OnlineInstaller` is retained for existing links and uses the permanent update-and-start path. `-OnlineRun` starts a verified temporary session and waits for the elevated app to exit before cleanup. There is no offline bypass option. `-UpdateOnly` also offers to install the prerequisite when missing, with administrator approval, then reports the revision and changed/removed file counts; it exits with an error if the check fails.

Developer launch of the checkout from an administrator PowerShell 7 session

```powershell
pwsh -NoProfile -ExecutionPolicy Bypass -STA -File .\WindowsAcolyte.ps1 -Development
```

Create desktop shortcuts in **Windows Tools > WindowsAcolyte Desktop Shortcut Creator**. WA means WindowsAcolyte. WA Install GitHub and WA Install Website update the permanent installation. WA Online GitHub and WA Online Website use a verified temporary copy. All four new shortcuts retrieve their selected starter URL on every launch; they do not invoke the installed local starter. The domain currently redirects to the GitHub starter; both entry sources check GitHub and retrieve commit-pinned files. The elevated app is awaited before cleanup. Profiles and backups stay in their existing persistent locations; online-session logs are written to the persistent WindowsAcolyte logs directory. Previously created links keep their original behavior.

## Configuration and persistence

| Location or variable | Purpose |
|---|---|
| `%LOCALAPPDATA%\WindowsAcolyte` | Installed app, modules, logos and both READMEs |
| `.installed-release.json` inside installation | Last verified GitHub revision, UTC check time and managed-file list |
| `.update.lock` / `.updates` inside installation | Update serialization and staging/rollback workspace |
| `%LOCALAPPDATA%\WindowsAcolyte\logs` | Structured exception logs for checked launches |
| `%LOCALAPPDATA%\WindowsAcolyte\ExplorerViewBackups` | Typed current-user folder-view/template/history snapshots; keep private |
| `%ProgramFiles%\WindowsAcolyte-Run-*` | Temporary runtime with access limited to Administrators and SYSTEM |
| `%LOCALAPPDATA%\WindowsAcolyte\GamingOptimizer` | Gaming optimizer profile JSON files |
| `%ProgramData%\WindowsAcolyte\GamingOptimizer` | Saved original optional input/USB, CEIP, BITS and memory-compression settings, including user-SID-scoped input backups |
| `%ProgramData%\WindowsAcolyte\ShortcutArrowOverlay` | Protected transparent ICO and original typed overlay value |
| `%USERPROFILE%` and Desktop/Downloads folders | Default report and downloader destinations |

The updater uses public GitHub HTTPS endpoints (`api.github.com` and `raw.githubusercontent.com`). The managed-file allowlist covers the app, starter, both READMEs, module scripts and logo PNG/ICO/SVG assets. Profiles, logs, backups and untracked custom modules are retained in their persistent locations. Checked launches exclude custom modules from the protected runtime. Previously tracked managed files removed from GitHub are removed from the cache. Other policy and developer documents remain available in the repository.

Explorer View Normalizer discovers the installed folder-type catalog, sets current-user `FolderTypes\...\TopViews` grouping defaults, and repairs existing `Shell`, `ComDlg` and `ComDlgLegacy` view entries. Disabling grouping preserves saved columns but clears legacy binary `Streams\Defaults` overrides. Resetting saved views is a separate action that also removes layouts/history. Apply touches selected options only, saves a typed view snapshot first, and stops on errors. Restore selects a snapshot and replaces its captured view keys after confirmation, with a pre-restore rescue snapshot; unrelated Explorer options are outside that restore. Operations run in a background worker with the shell's active-operation warning. Status is registry readback, not proof of live window behavior. Close/reopen Explorer and applications with file dialogs. Special views/custom dialogs and major Windows upgrades remain limitations; no universal grouping lock is claimed. See the [module guide](https://github.com/ReAlNoMo/WindowsAcolyte/blob/main/README.md) for details.

## Development and testing

Edit the checkout and use the developer command above. Preserve control names/event wiring, module registration and Light/Dark resources. Add modules through the existing registry contract. Use isolated test storage and mocked system-write APIs where possible; do not assume registry readback proves runtime performance.

From the repository root:

```powershell
pwsh -NoProfile -STA -File .\tests\Test-GamingOptimizer.ps1
pwsh -NoProfile -STA -File .\tests\Test-GamingOptimizerLayout.ps1
pwsh -NoProfile -STA -File .\tests\Test-GamingOptimizerAudit.ps1
pwsh -NoProfile -STA -File .\tests\Test-GamingOptimizerInput.ps1
pwsh -NoProfile -STA -File .\tests\Test-GamingOptimizerUsb.ps1
pwsh -NoProfile -STA -File .\tests\Test-ShortcutArrowVisibility.ps1
pwsh -NoProfile -STA -File .\tests\Test-ExplorerViewNormalizer.ps1
pwsh -NoProfile -STA -File .\tests\Test-ProcessingOverlay.ps1
pwsh -NoProfile -STA -File .\tests\Test-ProcessingExplorerLoad.ps1
pwsh -NoProfile -STA -File .\tests\Test-ProcessingExplorerLoad.ps1 -Modal
pwsh -NoProfile -STA -File .\tests\Test-RecommendedTools.ps1
pwsh -NoProfile -STA -File .\tests\Test-ThemeColors.ps1
pwsh -NoProfile -STA -File .\tests\Test-DesktopShortcutCreator.ps1
pwsh -NoProfile -File .\tests\Test-OnlineRun.ps1
powershell.exe -NoProfile -File .\tests\Test-PowerShellBootstrap.ps1
pwsh -NoProfile -File .\tests\Test-LocalUpdater.ps1
powershell.exe -NoProfile -File .\tests\Test-LocalUpdater.ps1
```

These scripts cover isolated temporary HKCU/file IO, simulated system writes, hub providers, power plans and CEIP/BITS/memory-compression Apply and Reset, WPF views and link routing, compact Gaming Optimizer rows, search navigation, selection persistence, anti-cheat deselection, detail dialogs and review cancellation at 540/900/1280 pixels in both themes, plus short/actual shell viewports and updater online-check gating, changed/missing files, document synchronization, corrupt downloads, syntax errors, locks and rollback. They do not establish full live hardware, driver, download-source or game-performance correctness. `Test-GamingOptimizerAudit.ps1 -ReadOnly` additionally reads production status from the current machine.

## Build and deployment

No compilation or bundling is required. Publish reviewed scripts/docs to GitHub `main`. Then run the installed starter with `-UpdateOnly` and verify its recorded revision against GitHub. The updater installs each selected file from a single immutable commit, including its own starter. Module additions therefore become available on the next checked launch.

Before declaring work finished, review the app/UI version and current-version text, relevant README sections, version history and support policy; run tests appropriate to the change; commit/push authorized changes; update the local installation; compare the remote commit and installed file/document hashes. The outer local overview must match this published overview. State any unverified live behavior explicitly. Functional releases receive an appropriate version bump; documentation-only edits do not automatically require another release number.

## Troubleshooting and recovery

- **First launch after updating from 2.1.1 or earlier** An older local starter can update the installation before it learns the new launch path. Rerun the updated starter or use a current online shortcut.
- **Startup blocked:** check connectivity to GitHub, proxy/firewall and API rate limits, then retry. A failed online check deliberately does not start an older app silently.
- **PowerShell 7 missing:** the current starter offers installation, requests Windows administrator approval after Yes, and automatically continues startup after verified setup. For an older installed starter that cannot update without PowerShell 7, rerun a current Quick Start command. If setup fails, follow the specific error or install the supported package from [Microsoft](https://aka.ms/powershell).
- **Module missing:** check the installed module file, last verified revision, registration and JSONL error log. Modules are loaded when the app starts; close and reopen an already running app after synchronization.
- **Locked destination:** close the process holding that file and retry. A failed update must not start the app; incomplete rollback reports its retained recovery directory.
- **No longer needed:** use the relevant Reset/Restore action before uninstalling if you want original system settings restored. Deleting the app does not undo registry, device, input or power-plan changes.
- **Downloaders fail:** verify destination permissions and current upstream availability. Their sources are independent of the GitHub app-update check.

## Security and limitations

The application runs elevated and includes security-impacting and experimental tweaks. Read the per-setting warnings, preserve backups and test controlled changes. `APPLIED` verifies stored configuration, not a measured FPS/latency improvement or reboot completion. External tool cards open publisher pages; they do not install tools. A prominent English warning panel above the list distinguishes third-party responsibility, external privacy/download conditions and statutory liability limits. Its gold border, warning icon and explicit heading remain visible in both themes. The report button opens GitHub Issues without submitting a report; use the private route in SECURITY.md for sensitive security details.

The update path trusts this project's GitHub repository over HTTPS and checks Git blob identity; it is not an independent signed-release verification system. Public GitHub availability and rate limits affect launch. GitHub tags/releases are separate from source-version text; updating `main` does not create a GitHub Release automatically. Screenshots are illustrative and are not regenerated with every release.

## Contributing and license

See [CONTRIBUTING.md](https://github.com/ReAlNoMo/WindowsAcolyte/blob/main/CONTRIBUTING.md), [CODE_OF_CONDUCT.md](https://github.com/ReAlNoMo/WindowsAcolyte/blob/main/CODE_OF_CONDUCT.md), [SECURITY.md](https://github.com/ReAlNoMo/WindowsAcolyte/blob/main/SECURITY.md) and the pull request template. The project uses the MIT license.

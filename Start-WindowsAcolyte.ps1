#Requires -Version 5.1
param([switch]$OnlineInstaller, [switch]$UpdateOnly, [switch]$OnlineRun)

# The desktop link uses Windows PowerShell so Store updates cannot break its target.
# Dot sourcing exposes the updater for tests without installing or launching anything.
function Get-WAUJson {
    param([string]$Uri)
    Invoke-RestMethod -Uri $Uri -Headers @{'User-Agent'='WindowsAcolyte-Updater'; 'Cache-Control'='no-cache'} -TimeoutSec 25 -ErrorAction Stop
}

function Save-WAUDownload {
    param([string]$Uri, [string]$Path, [int]$TimeoutSec = 60)
    Invoke-WebRequest -Uri $Uri -OutFile $Path -UseBasicParsing -Headers @{'User-Agent'='WindowsAcolyte-Updater'; 'Cache-Control'='no-cache'} -TimeoutSec $TimeoutSec -ErrorAction Stop | Out-Null
}

function Test-WAUManagedPath {
    param([string]$Path)
    # Only application files, never profiles, logs, backups or arbitrary remote paths.
    return $Path -cmatch '\A(WindowsAcolyte\.ps1|Start-WindowsAcolyte\.ps1|README\.md|docs/README\.md|modules/[A-Za-z0-9_-]+\.ps1|logo/[A-Za-z0-9_-]+\.(png|ico|svg))\z'
}

function Get-WAUBlobHash {
    param([string]$Path)
    $bytes = [IO.File]::ReadAllBytes($Path)
    $header = [Text.Encoding]::ASCII.GetBytes("blob $($bytes.Length)`0")
    $hash = [Security.Cryptography.SHA1]::Create()
    try {
        $null = $hash.TransformBlock($header, 0, $header.Length, $header, 0)
        $null = $hash.TransformFinalBlock($bytes, 0, $bytes.Length)
        return ([BitConverter]::ToString($hash.Hash)).Replace('-', '').ToLowerInvariant()
    } finally { $hash.Dispose() }
}

function Get-WAURelease {
    param([string]$Revision)
    $api = 'https://api.github.com/repos/ReAlNoMo/WindowsAcolyte'
    if (-not $Revision) { $Revision = (Get-WAUJson "$api/commits/main").sha }
    if ($Revision -notmatch '\A[0-9a-f]{40}\z') { throw 'Invalid release commit ID.' }
    $tree = Get-WAUJson "$api/git/trees/$($Revision)?recursive=1"
    if ($tree.truncated -ne $false -or -not $tree.tree) { throw 'GitHub returned an incomplete file list.' }
    $files = @($tree.tree | Where-Object { Test-WAUManagedPath $_.path })
    $seen = @{}
    foreach ($file in $files) {
        if ($seen.ContainsKey($file.path) -or $file.type -ne 'blob' -or $file.mode -notin @('100644','100755') -or $file.sha -notmatch '^[0-9a-f]{40}$') {
            throw 'GitHub returned an invalid or duplicate application file.'
        }
        $seen[$file.path] = $true
    }
    foreach ($required in @('WindowsAcolyte.ps1','Start-WindowsAcolyte.ps1','README.md','modules/08-DesktopShortcutCreator.ps1')) {
        if (-not $seen.ContainsKey($required)) { throw "Release is missing required file: $required" }
    }
    return @{Revision=$Revision; Files=$files}
}

function Set-WAUStatus {
    param([string]$Text)
    if ($script:WAUStatusLabel) {
        $script:WAUStatusLabel.Text = $Text
        [System.Windows.Forms.Application]::DoEvents()
    }
}

function Test-WAUStagedScripts {
    param([string]$Directory, [string]$ParserHost)
    if (-not (Test-Path -LiteralPath $Directory)) { return }
    $files = @(Get-ChildItem -LiteralPath $Directory -Recurse -File -Filter '*.ps1')
    if (-not $files.Count) { return }
    # The app uses PS7 syntax (including null-conditional access). Validate with
    # its actual runtime, not the PS5.1 parser hosting the desktop bootstrap.
    if ($PSVersionTable.PSVersion.Major -lt 7) {
        if (-not $ParserHost) { $ParserHost = Find-WAUPowerShell7 }
        $safeDirectory = $Directory.Replace("'", "''")
        $validation = @'
$ErrorActionPreference = 'Stop'
foreach ($file in Get-ChildItem -LiteralPath '__DIRECTORY__' -Recurse -File -Filter '*.ps1') {
    $tokens=$null; $errors=$null
    $null=[Management.Automation.Language.Parser]::ParseInput([IO.File]::ReadAllText($file.FullName),[ref]$tokens,[ref]$errors)
    if ($errors.Count) { throw ('Invalid PowerShell syntax: ' + $file.Name) }
}
'@
        $validation = $validation.Replace('__DIRECTORY__', $safeDirectory)
        $encoded = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($validation))
        $output = & $parserHost -NoProfile -NonInteractive -EncodedCommand $encoded 2>&1
        if ($LASTEXITCODE -ne 0) { throw "Staged application scripts failed PowerShell 7 validation. $output" }
    } else {
        foreach ($file in $files) {
            $tokens=$null; $errors=$null
            $null=[Management.Automation.Language.Parser]::ParseInput([IO.File]::ReadAllText($file.FullName),[ref]$tokens,[ref]$errors)
            if ($errors.Count) { throw "Downloaded PowerShell file has syntax errors: $($file.Name)" }
        }
    }
    # The starter itself must also remain compatible with its PS5.1 host.
    $starter = Join-Path $Directory 'Start-WindowsAcolyte.ps1'
    if (Test-Path -LiteralPath $starter) {
        $tokens=$null; $errors=$null
        $null=[Management.Automation.Language.Parser]::ParseInput([IO.File]::ReadAllText($starter),[ref]$tokens,[ref]$errors)
        if ($errors.Count) { throw 'Downloaded starter is incompatible with the current host.' }
    }
}

function Sync-WAUInstallation {
    param([Parameter(Mandatory)][string]$InstallPath)
    $InstallPath = [IO.Path]::GetFullPath($InstallPath)
    [void][IO.Directory]::CreateDirectory($InstallPath)
    $lock = $null
    $work = $null
    try {
        # Serialize checks/updates from simultaneous clicks. Never run with a partial update.
        $lock = [IO.File]::Open((Join-Path $InstallPath '.update.lock'), 'OpenOrCreate', 'ReadWrite', 'None')
        Set-WAUStatus 'Checking GitHub for the latest version...'
        $release = Get-WAURelease
        $statePath = Join-Path $InstallPath '.installed-release.json'
        $previous = @()
        if (Test-Path -LiteralPath $statePath) {
            $state = [IO.File]::ReadAllText($statePath) | ConvertFrom-Json -ErrorAction Stop
            $previous = @($state.Files)
            foreach ($path in $previous) {
                if (-not (Test-WAUManagedPath $path)) { throw 'Invalid managed path in local update state.' }
            }
        }
        $work = Join-Path $InstallPath ('.updates/' + [guid]::NewGuid().ToString('N'))
        [void][IO.Directory]::CreateDirectory($work)
        $changed = @()
        $paths = @($release.Files | ForEach-Object { $_.path })
        foreach ($file in $release.Files) {
            $destination = Join-Path $InstallPath $file.path
            if ((Test-Path -LiteralPath $destination -PathType Leaf) -and (Get-WAUBlobHash $destination) -eq $file.sha) { continue }
            Set-WAUStatus ("Downloading: " + $file.path)
            $staged = Join-Path (Join-Path $work 'new') $file.path
            [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($staged))
            # Every file comes from the same immutable commit, even if main changes mid-download.
            Save-WAUDownload "https://raw.githubusercontent.com/ReAlNoMo/WindowsAcolyte/$($release.Revision)/$($file.path)" $staged
            if ((Get-WAUBlobHash $staged) -ne $file.sha) { throw "Downloaded file failed integrity check: $($file.path)" }
            $changed += $file.path
        }
        Test-WAUStagedScripts (Join-Path $work 'new')
        $removed = @($previous | Where-Object { $_ -notin $paths })
        $operations = @($changed) + @($removed) + @('.installed-release.json')
        $newState = @{Revision=$release.Revision; CheckedUtc=[DateTime]::UtcNow.ToString('o'); Files=$paths} | ConvertTo-Json -Depth 4
        [IO.File]::WriteAllText((Join-Path $work 'state.json'), $newState)
        # Back up all destinations before mutating any application file.
        $existed = @{}
        foreach ($path in $operations) {
            $destination = Join-Path $InstallPath $path
            $existed[$path] = Test-Path -LiteralPath $destination -PathType Leaf
            if ($existed[$path]) {
                $backup = Join-Path (Join-Path $work 'old') $path
                [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($backup))
                [IO.File]::Copy($destination, $backup)
            }
        }
        Set-WAUStatus 'Applying verified update...'
        $applied = [Collections.Generic.List[string]]::new()
        try {
            foreach ($path in $operations) {
                $destination = Join-Path $InstallPath $path
                [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($destination))
                # Record first so a partially failed write is also rolled back.
                $applied.Add($path)
                if ($path -eq '.installed-release.json') { [IO.File]::Copy((Join-Path $work 'state.json'), $destination, $true) }
                elseif ($path -in $removed) { [IO.File]::Delete($destination) }
                else {
                    [IO.File]::Copy((Join-Path (Join-Path $work 'new') $path), $destination, $true)
                    $expected = $release.Files | Where-Object path -eq $path
                    if ((Get-WAUBlobHash $destination) -ne $expected.sha) { throw "Installed file failed integrity check: $path" }
                }
            }
        } catch {
            $updateFailure = $_
            $rollbackFailures = @()
            for ($index=$applied.Count-1; $index -ge 0; $index--) {
                $path = $applied[$index]
                try {
                    $destination = Join-Path $InstallPath $path
                    if ($existed[$path]) { [IO.File]::Copy((Join-Path (Join-Path $work 'old') $path), $destination, $true) }
                    else { [IO.File]::Delete($destination) }
                } catch { $rollbackFailures += $path }
            }
            if ($rollbackFailures.Count) {
                $retainedBackup = $work
                $work = $null
                throw "Update failed; rollback incomplete for $($rollbackFailures -join ', '). Recovery files: $retainedBackup. App start blocked."
            }
            throw $updateFailure
        }
        return [pscustomobject]@{Revision=$release.Revision; Updated=$changed.Count; Removed=$removed.Count}
    } finally {
        if ($work -and [IO.Directory]::Exists($work)) {
            # Validate the absolute cleanup target within this installation before recursive deletion.
            $safeRoot = [IO.Path]::GetFullPath((Join-Path $InstallPath '.updates')) + [IO.Path]::DirectorySeparatorChar
            $fullWork = [IO.Path]::GetFullPath($work)
            if ($fullWork.StartsWith($safeRoot, [StringComparison]::OrdinalIgnoreCase)) {
                try { [IO.Directory]::Delete($fullWork, $true) } catch { Write-Warning 'Could not remove temporary update files.' }
            }
        }
        if ($lock) { $lock.Dispose() }
    }
}

function Find-WAUPowerShell7 {
    Find-WAUProtectedPowerShell7
}

function Test-WAUAdministrator {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = [Security.Principal.WindowsPrincipal]::new($identity)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Find-WAUProtectedPowerShell7 {
    param([switch]$Optional)
    $programFiles = [Environment]::GetFolderPath('ProgramFiles')
    $msi = Join-Path $programFiles 'PowerShell\7\pwsh.exe'
    $candidates = @($msi)
    $package = Get-AppxPackage -Name Microsoft.PowerShell -ErrorAction SilentlyContinue |
        Where-Object { $_.PublisherId -eq '8wekyb3d8bbwe' -and $_.InstallLocation } |
        Sort-Object Version -Descending | Select-Object -First 1
    if ($package) {
        $exe = Join-Path $package.InstallLocation 'pwsh.exe'
        $candidates += $exe
    }
    foreach ($candidate in $candidates) {
        if ([IO.File]::Exists($candidate)) {
            try {
                $major = & $candidate -NoProfile -NonInteractive -Command '$PSVersionTable.PSVersion.Major' 2>$null
                if ($LASTEXITCODE -eq 0 -and [int]([string]($major | Select-Object -First 1)) -ge 7) { return $candidate }
            } catch {}
        }
    }
    if (-not $Optional) { throw 'A working system-wide PowerShell 7 installation or official Microsoft Store package was not found.' }
}

function Install-WAUPowerShell7 {
    if (-not (Test-WAUAdministrator)) { throw 'PowerShell installation requires administrator approval.' }
    $mutex = [Threading.Mutex]::new($false, 'Global\WindowsAcolyte-PowerShellSetup')
    $locked = $false
    $session = $null
    $setupForm = $null
    try {
        try { $locked = $mutex.WaitOne(30000) } catch [Threading.AbandonedMutexException] { $locked = $true }
        if (-not $locked) { throw 'Another PowerShell installation is in progress. Retry shortly.' }
        if (Find-WAUProtectedPowerShell7 -Optional) { return }
        Add-Type -AssemblyName System.Windows.Forms
        $setupForm = New-Object System.Windows.Forms.Form
        $setupForm.Text = 'WindowsAcolyte - Installing PowerShell 7'
        $setupForm.Width = 560; $setupForm.Height = 145
        $setupForm.StartPosition = 'CenterScreen'
        $setupForm.ControlBox = $false
        $label = New-Object System.Windows.Forms.Label
        $label.Dock = 'Fill'; $label.Padding = 20
        $label.Text = 'Downloading and installing the official Microsoft PowerShell 7 package. Please wait...'
        $setupForm.Controls.Add($label)
        $setupForm.Show()
        $setupForm.Refresh()
        $architecture = $env:PROCESSOR_ARCHITEW6432
        if (-not $architecture) { $architecture = $env:PROCESSOR_ARCHITECTURE }
        $architecture = switch ($architecture) {
            'AMD64' { 'x64' }
            'ARM64' { 'arm64' }
            'x86' { 'x86' }
            default { throw 'Unsupported Windows architecture for automatic PowerShell installation.' }
        }
        # 7.6 LTS supplies the system-wide MSI required by this bootstrap.
        $releases = Get-WAUJson 'https://api.github.com/repos/PowerShell/PowerShell/releases?per_page=100'
        $release = $releases | Where-Object { -not $_.draft -and -not $_.prerelease -and $_.tag_name -match '\Av7\.6\.\d+\z' } |
            Sort-Object { [version]$_.tag_name.Substring(1) } -Descending | Select-Object -First 1
        if (-not $release) { throw 'The official PowerShell 7.6 LTS installer could not be resolved.' }
        $version = $release.tag_name.Substring(1)
        $name = "PowerShell-$version-win-$architecture.msi"
        $asset = @($release.assets | Where-Object name -eq $name)
        if ($asset.Count -ne 1) { throw "The official PowerShell installer is unavailable for $architecture." }
        $session = New-WAUProtectedSession
        $installer = Join-Path $session $name
        Save-WAUDownload "https://github.com/PowerShell/PowerShell/releases/download/v$version/$name" $installer -TimeoutSec 300
        $signature = Get-AuthenticodeSignature -LiteralPath $installer -ErrorAction Stop
        if ($signature.Status -ne 'Valid' -or -not $signature.SignerCertificate -or
            $signature.SignerCertificate.GetNameInfo([Security.Cryptography.X509Certificates.X509NameType]::SimpleName, $false) -ne 'Microsoft Corporation') {
            throw 'PowerShell installer signature validation failed. Installation was blocked.'
        }
        $arguments = @('/i', ('"' + $installer + '"'), '/qn', '/norestart', 'ALLUSERS=1', 'ADD_PATH=1', 'ENABLE_PSREMOTING=0')
        $process = Start-Process -FilePath (Join-Path ([Environment]::SystemDirectory) 'msiexec.exe') -ArgumentList $arguments -WindowStyle Hidden -Wait -PassThru -ErrorAction Stop
        if ($process.ExitCode -eq 1602) { throw 'PowerShell installation was cancelled.' }
        if ($process.ExitCode -eq 1618) { throw 'Windows Installer is busy with another installation. Retry when it finishes.' }
        if ($process.ExitCode -notin @(0,3010)) { throw "PowerShell installation failed with Windows Installer code $($process.ExitCode)." }
        if (-not (Find-WAUProtectedPowerShell7 -Optional)) {
            throw 'PowerShell installation completed, but PowerShell 7 could not be started. Restart Windows if requested, then retry.'
        }
    } finally {
        if ($setupForm) { $setupForm.Dispose() }
        if ($session) { Remove-WAUProtectedSession $session }
        if ($locked) { $mutex.ReleaseMutex() }
        $mutex.Dispose()
    }
}

function Confirm-WAUPowerShell7Installation {
    Add-Type -AssemblyName System.Windows.Forms
    $message = "WindowsAcolyte requires PowerShell 7.`n`nInstall the official Microsoft PowerShell 7.6 LTS package for all users now? Windows may request administrator approval.`n`nAfter a successful installation, WindowsAcolyte will continue automatically."
    $choice = [System.Windows.Forms.MessageBox]::Show(
        [System.Windows.Forms.IWin32Window]$script:WAUForm,
        $message, 'WindowsAcolyte - Install PowerShell 7',
        [System.Windows.Forms.MessageBoxButtons]::YesNo,
        [System.Windows.Forms.MessageBoxIcon]::Question,
        [System.Windows.Forms.MessageBoxDefaultButton]::Button2)
    return $choice -eq [System.Windows.Forms.DialogResult]::Yes
}

function Initialize-WAUPowerShell7 {
    $pwsh = Find-WAUProtectedPowerShell7 -Optional
    if (-not $pwsh) {
        if (-not (Confirm-WAUPowerShell7Installation)) {
            throw 'PowerShell 7 installation was declined. WindowsAcolyte was not started. Run the same command again when you are ready to install.'
        }
        Set-WAUStatus 'PowerShell 7 is missing. Installing the official Microsoft package (administrator approval required)...'
        if (Test-WAUAdministrator) { Install-WAUPowerShell7 }
        else { Invoke-WAUProtectedStart -PowerShellOnly }
        $pwsh = Find-WAUProtectedPowerShell7
    }
    return $pwsh
}

function New-WAUProtectedSession {
    $parent = [Environment]::GetFolderPath('ProgramFiles')
    if (-not [IO.Path]::IsPathRooted($parent) -or -not [IO.Directory]::Exists($parent)) {
        throw 'Windows did not provide a Program Files directory for the protected runtime.'
    }
    $session = Join-Path $parent ('WindowsAcolyte-Run-' + [guid]::NewGuid().ToString('N'))
    $security = [Security.AccessControl.DirectorySecurity]::new()
    $security.SetAccessRuleProtection($true, $false)
    $security.SetOwner([Security.Principal.SecurityIdentifier]::new('S-1-5-32-544'))
    foreach ($sid in @('S-1-5-18','S-1-5-32-544')) {
        $identity = [Security.Principal.SecurityIdentifier]::new($sid)
        $rule = [Security.AccessControl.FileSystemAccessRule]::new($identity, 'FullControl', 'ContainerInherit,ObjectInherit', 'None', 'Allow')
        $security.AddAccessRule($rule)
    }
    # Windows PowerShell 5.1 applies the DACL at directory creation.
    [void][IO.Directory]::CreateDirectory($session, $security)
    return $session
}

function Remove-WAUProtectedSession {
    param([string]$Session)
    $parent = [Environment]::GetFolderPath('ProgramFiles')
    $fullPath = [IO.Path]::GetFullPath($Session)
    if ([IO.Path]::GetDirectoryName($fullPath) -ne $parent -or
        [IO.Path]::GetFileName($fullPath) -notmatch '\AWindowsAcolyte-Run-[0-9a-f]{32}\z') {
        throw 'Invalid protected runtime cleanup path.'
    }
    try {
        $entries = @(Get-Item -LiteralPath $fullPath -Force -ErrorAction Stop)
        if (-not ($entries[0].Attributes -band [IO.FileAttributes]::ReparsePoint)) {
            $entries += @(Get-ChildItem -LiteralPath $fullPath -Force -Recurse -ErrorAction Stop)
        }
        if ($entries | Where-Object { $_.Attributes -band [IO.FileAttributes]::ReparsePoint }) {
            throw 'Runtime directory contains a reparse point.'
        }
        [IO.Directory]::Delete($fullPath, $true)
    } catch {
        Add-Type -AssemblyName System.Windows.Forms
        [void][System.Windows.Forms.MessageBox]::Show("Could not remove the protected runtime directory:$([Environment]::NewLine)$fullPath", 'WindowsAcolyte - Cleanup')
    }
}

function Invoke-WAUProtectedSession {
    param([string]$Revision, [string]$CachePath)
    if (-not (Test-WAUAdministrator)) { throw 'The protected app requires administrator approval.' }
    $pwsh = Initialize-WAUPowerShell7
    $release = Get-WAURelease -Revision $Revision
    $session = New-WAUProtectedSession
    try {
        foreach ($file in $release.Files) {
            $destination = Join-Path $session $file.path
            [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($destination))
            if ($CachePath) {
                try {
                    $cached = [IO.FileInfo]::new((Join-Path $CachePath $file.path))
                    if ($cached.Exists -and $cached.Length -eq $file.size -and -not ($cached.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
                        $read = [IO.File]::Open($cached.FullName, 'Open', 'Read', 'Read')
                        try {
                            if ($read.Length -eq $file.size) {
                                $write = [IO.File]::Open($destination, 'CreateNew', 'Write', 'None')
                                try { $read.CopyTo($write) } finally { $write.Dispose() }
                            }
                        } finally { $read.Dispose() }
                    }
                } catch [IO.IOException] {} catch [UnauthorizedAccessException] {}
            }
            if (-not [IO.File]::Exists($destination) -or (Get-WAUBlobHash $destination) -ne $file.sha) {
                Save-WAUDownload "https://raw.githubusercontent.com/ReAlNoMo/WindowsAcolyte/$($release.Revision)/$($file.path)" $destination
                if ((Get-WAUBlobHash $destination) -ne $file.sha) { throw "Release file failed integrity check: $($file.path)" }
            }
        }
        Test-WAUStagedScripts -Directory $session -ParserHost $pwsh
        $logRoot = Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'WindowsAcolyte\logs'
        Push-Location -LiteralPath $session
        try {
            & $pwsh -NoProfile -ExecutionPolicy Bypass -STA -File (Join-Path $session 'WindowsAcolyte.ps1') -LogRoot $logRoot
            if ($LASTEXITCODE -ne 0) { throw "WindowsAcolyte exited with code $LASTEXITCODE." }
        } finally { Pop-Location }
    } finally {
        Remove-WAUProtectedSession $session
    }
}

function Invoke-WAUProtectedStart {
    param([string]$Revision, [string]$CachePath, [switch]$PowerShellOnly)
    if ($Revision -and $Revision -notmatch '\A[0-9a-f]{40}\z') { throw 'Invalid release commit ID.' }
    # Pass the loaded runner across UAC without elevating a user-writable script path.
    $names = @('Get-WAUJson','Save-WAUDownload','Test-WAUAdministrator','Find-WAUProtectedPowerShell7',
        'New-WAUProtectedSession','Remove-WAUProtectedSession','Install-WAUPowerShell7')
    if (-not $PowerShellOnly) {
        $names += @('Test-WAUManagedPath','Get-WAUBlobHash','Get-WAURelease','Test-WAUStagedScripts',
            'Set-WAUStatus','Confirm-WAUPowerShell7Installation','Initialize-WAUPowerShell7','Invoke-WAUProtectedSession')
    }
    $definitions = foreach ($name in $names) {
        "function $name {" + (Get-Command $name -CommandType Function).Definition + [Environment]::NewLine + '}'
    }
    $command = @'
$ErrorActionPreference = 'Stop'
$systemDirectory = [Environment]::SystemDirectory
$env:Path = $systemDirectory + ';' + [Environment]::GetFolderPath('Windows')
$env:PSModulePath = [IO.Path]::Combine($PSHOME,'Modules')
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
'@
    $command += [Environment]::NewLine + ($definitions -join [Environment]::NewLine) + [Environment]::NewLine
    $cacheArgument = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($CachePath))
    if ($PowerShellOnly) { $command += 'try { Install-WAUPowerShell7 }' }
    else { $command += "try { Invoke-WAUProtectedSession -Revision '$Revision' -CachePath ([Text.Encoding]::UTF8.GetString([Convert]::FromBase64String('$cacheArgument'))) }" }
    $command += @'
 catch {
    Add-Type -AssemblyName System.Windows.Forms
    [void][System.Windows.Forms.MessageBox]::Show($_.Exception.Message, 'WindowsAcolyte - Start blocked', 'OK', 'Error')
    exit 71
}
'@
    # Compress the in-memory runner to stay below Windows' command-line limit.
    $buffer = [IO.MemoryStream]::new()
    $gzip = [IO.Compression.GZipStream]::new($buffer, [IO.Compression.CompressionMode]::Compress, $true)
    $bytes = [Text.Encoding]::UTF8.GetBytes($command)
    $gzip.Write($bytes, 0, $bytes.Length)
    $gzip.Dispose()
    $payload = [Convert]::ToBase64String($buffer.ToArray())
    $buffer.Dispose()
    $wrapper = "`$payload='$payload';" + @'

$stream = [IO.MemoryStream]::new([Convert]::FromBase64String($payload))
$gzip = [IO.Compression.GZipStream]::new($stream,[IO.Compression.CompressionMode]::Decompress)
$reader = [IO.StreamReader]::new($gzip)
try { & ([scriptblock]::Create($reader.ReadToEnd())) }
finally { $reader.Dispose(); $stream.Dispose() }
'@
    $encoded = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($wrapper))
    $systemDirectory = [Environment]::SystemDirectory
    if ([Environment]::Is64BitOperatingSystem -and -not [Environment]::Is64BitProcess) {
        $systemDirectory = Join-Path ([Environment]::GetFolderPath('Windows')) 'Sysnative'
    }
    $hostPath = Join-Path $systemDirectory 'WindowsPowerShell\v1.0\powershell.exe'
    if ($script:WAUForm) { $script:WAUForm.Hide() }
    $arguments = @('-NoProfile','-NonInteractive','-STA','-EncodedCommand',$encoded)
    try {
        $process = Start-Process -FilePath $hostPath -WorkingDirectory ([Environment]::GetFolderPath('Windows')) -Verb RunAs -WindowStyle Hidden -ArgumentList $arguments -Wait -PassThru -ErrorAction Stop
    } catch [System.ComponentModel.Win32Exception] {
        if ($_.Exception.NativeErrorCode -eq 1223) { throw 'Administrator approval was cancelled. WindowsAcolyte was not started.' }
        throw
    } finally {
        if ($script:WAUForm -and $PowerShellOnly) { $script:WAUForm.Show() }
    }
    if ($process.ExitCode -eq 71) { throw 'The administrator process reported a startup or PowerShell installation failure. See its error message for details.' }
    if ($process.ExitCode -ne 0) { throw "WindowsAcolyte exited with code $($process.ExitCode)." }
}

function Invoke-WAULocalStart {
    param([string]$InstallPath, [switch]$OnlyUpdate)
    if (Test-WAUAdministrator) {
        throw 'Run installation or update-only from a regular PowerShell window. The app requests elevation separately.'
    }
    $null = Initialize-WAUPowerShell7
    Set-WAUStatus 'Checking GitHub for the latest WindowsAcolyte version...'
    $result = Sync-WAUInstallation -InstallPath $InstallPath
    if ($OnlyUpdate) { return $result }
    Invoke-WAUProtectedStart -Revision $result.Revision -CachePath $InstallPath
}

function Invoke-WAUOnlineRun {
    Invoke-WAUProtectedStart
}

if ($MyInvocation.InvocationName -ne '.') {
    $ErrorActionPreference = 'Stop'
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    $script:WAUForm = $null
    $script:WAUStatusLabel = $null
    try {
        if (-not $UpdateOnly) {
            Add-Type -AssemblyName System.Windows.Forms
            $script:WAUForm = New-Object System.Windows.Forms.Form
            $script:WAUForm.Text = 'WindowsAcolyte - Update Check'
            $script:WAUForm.Width = 560; $script:WAUForm.Height = 145
            $script:WAUForm.StartPosition = 'CenterScreen'
            $script:WAUForm.FormBorderStyle = 'FixedDialog'
            $script:WAUForm.ControlBox = $false
            $script:WAUStatusLabel = New-Object System.Windows.Forms.Label
            $script:WAUStatusLabel.Dock = 'Fill'
            $script:WAUStatusLabel.Padding = 20
            $script:WAUStatusLabel.Text = 'Checking GitHub before starting WindowsAcolyte...'
            $script:WAUForm.Controls.Add($script:WAUStatusLabel)
            $script:WAUForm.Show()
        }
        # -OnlineInstaller is retained for existing links and uses the same checked update flow.
        if ($OnlineRun -and ($UpdateOnly -or $OnlineInstaller)) { throw 'OnlineRun cannot be combined with installation/update switches.' }
        if ($OnlineRun) { Invoke-WAUOnlineRun }
        else { Invoke-WAULocalStart -InstallPath (Join-Path $env:LOCALAPPDATA 'WindowsAcolyte') -OnlyUpdate:$UpdateOnly }
    } catch {
        if ($UpdateOnly) { Write-Error $_; exit 1 }
        [System.Windows.Forms.MessageBox]::Show("WindowsAcolyte could not start.`n`n$($_.Exception.Message)", 'WindowsAcolyte - Start blocked', 'OK', 'Error') | Out-Null
        exit 1
    } finally {
        if ($script:WAUForm) { $script:WAUForm.Dispose() }
    }
}

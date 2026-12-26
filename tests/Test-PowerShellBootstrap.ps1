# Run in Windows PowerShell 5.1 and PowerShell 7. Network, UAC and MSI execution are mocked.
$ErrorActionPreference = 'Stop'
. (Join-Path (Split-Path $PSScriptRoot -Parent) 'Start-WindowsAcolyte.ps1')
$testRoot = Join-Path ([IO.Path]::GetTempPath()) ('WindowsAcolyte-PowerShellTest-' + [guid]::NewGuid().ToString('N'))
$script:session = Join-Path $testRoot 'setup'
$script:installed = $false
$script:admin = $true
$script:exitCode = 0
$script:signatureStatus = 'Valid'
$script:signer = 'Microsoft Corporation'
$script:downloadFails = $false
$script:verifyFails = $false
$script:cancelUac = $false
$script:msiRuns = 0
$script:handoffs = 0
$script:checks = 0
$script:consent = $true
$script:consentRequests = 0
$script:architecture = 'x64'
$script:releases = @(
    @{tag_name='v7.7.0'; assets=@()},
    @{tag_name='v7.6.9'; assets=@()},
    @{tag_name='v7.6.10'; assets=@(@{name='PowerShell-7.6.10-win-x64.msi'; browser_download_url='https://untrusted.invalid/ignored'}, @{name='PowerShell-7.6.10-win-arm64.msi'}, @{name='PowerShell-7.6.10-win-x86.msi'})},
    @{tag_name='v7.6.99'; prerelease=$true; assets=@()}
)
# Use a unique mutex so tests cannot contend with a real bootstrap.
$definition = (Get-Command Install-WAUPowerShell7).Definition.Replace('Global\WindowsAcolyte-PowerShellSetup', ('Local\PowerShellTest-' + [guid]::NewGuid().ToString('N')))
Set-Item Function:Install-WAUPowerShell7 ([scriptblock]::Create($definition))
$env:PROCESSOR_ARCHITEW6432 = 'AMD64'

function Assert-Bootstrap($Condition, $Message) {
    if (-not $Condition) { throw $Message }
    $script:checks++
    "PASS: $Message"
}
function Assert-BootstrapFailure($Action, $Pattern) {
    $message = ''
    try { & $Action | Out-Null } catch { $message = $_.Exception.Message }
    Assert-Bootstrap ($message -match $Pattern) "Failure reports $Pattern"
}
function Test-WAUAdministrator { $script:admin }
function Confirm-WAUPowerShell7Installation {
    $script:consentRequests++
    return $script:consent
}
function Find-WAUProtectedPowerShell7 {
    param([switch]$Optional)
    if ($script:installed) { return 'fixture-pwsh.exe' }
    if (-not $Optional) { throw 'PowerShell still missing' }
}
function Get-WAUJson {
    param($Uri)
    if ($Uri -ne 'https://api.github.com/repos/PowerShell/PowerShell/releases?per_page=100') { throw 'Unexpected installer metadata source' }
    $script:releases
}
function New-WAUProtectedSession {
    [void][IO.Directory]::CreateDirectory($script:session)
    return $script:session
}
function Remove-WAUProtectedSession {
    param($Path)
    if ($Path -ne $script:session -or [IO.Path]::GetDirectoryName($Path) -ne $testRoot) { throw 'Unsafe test cleanup' }
    [IO.Directory]::Delete($Path, $true)
}
function Save-WAUDownload {
    param($Uri,$Path)
    if ($script:downloadFails) { throw 'Simulated installer download failure' }
    if ($Uri -ne "https://github.com/PowerShell/PowerShell/releases/download/v7.6.10/PowerShell-7.6.10-win-$($script:architecture).msi") { throw 'Unexpected installer download URL' }
    if ([IO.Path]::GetDirectoryName($Path) -ne $script:session) { throw 'Installer must be staged in the protected session' }
    [IO.File]::WriteAllText($Path, 'mock MSI; never executed')
}
function Get-AuthenticodeSignature {
    param($LiteralPath,$ErrorAction)
    if (-not [IO.File]::Exists($LiteralPath)) { throw 'Missing staged installer' }
    $certificate = [pscustomobject]@{}
    $certificate | Add-Member ScriptMethod GetNameInfo { param($Type,$Issuer) $script:signer }
    return [pscustomobject]@{Status=$script:signatureStatus; SignerCertificate=$certificate}
}
function Start-Process {
    param($FilePath,$ArgumentList,$WorkingDirectory,$Verb,$WindowStyle,[switch]$Wait,[switch]$PassThru,$ErrorAction)
    if (-not $Wait -or -not $PassThru -or $WindowStyle -ne 'Hidden') { throw 'Process must be awaited and hidden' }
    if ($Verb -eq 'RunAs') {
        $script:handoffs++
        if (($ArgumentList -join ' ').Length -gt 30000) { throw 'Compressed UAC command exceeds Windows limit' }
        if ($script:cancelUac) { throw [ComponentModel.Win32Exception]::new(1223) }
        $script:installed = -not $script:verifyFails
        return [pscustomobject]@{ExitCode=0}
    }
    if ($FilePath -ne (Join-Path ([Environment]::SystemDirectory) 'msiexec.exe') -or
        $ArgumentList -notcontains '/norestart' -or $ArgumentList -notcontains 'ALLUSERS=1' -or
        $ArgumentList -notcontains 'ENABLE_PSREMOTING=0') { throw 'Unexpected installer command' }
    $script:msiRuns++
    $script:installed = $script:exitCode -in @(0,3010) -and -not $script:verifyFails
    return [pscustomobject]@{ExitCode=$script:exitCode}
}

try {
    $script:installed = $true
    Assert-Bootstrap ((Initialize-WAUPowerShell7) -eq 'fixture-pwsh.exe' -and $script:msiRuns -eq 0) 'Existing PowerShell is reused'
    Assert-Bootstrap ($script:consentRequests -eq 0) 'Existing PowerShell does not trigger an installation offer'
    $script:installed = $false
    $script:consent = $false
    Assert-BootstrapFailure { Initialize-WAUPowerShell7 } 'installation was declined'
    Assert-Bootstrap ($script:msiRuns -eq 0 -and $script:handoffs -eq 0) 'Declining installation performs no MSI execution or elevation'
    $script:consent = $true
    foreach ($code in @(0,3010)) {
        $script:installed = $false
        $script:exitCode = $code
        Assert-Bootstrap ((Initialize-WAUPowerShell7) -eq 'fixture-pwsh.exe') "Successful MSI code $code resumes startup"
        Assert-Bootstrap (-not [IO.Directory]::Exists($script:session)) 'Installer staging is cleaned'
    }
    foreach ($architectureCase in @(@('ARM64','arm64'), @('x86','x86'))) {
        $script:installed = $false
        $env:PROCESSOR_ARCHITEW6432 = $architectureCase[0]
        $script:architecture = $architectureCase[1]
        Assert-Bootstrap ((Initialize-WAUPowerShell7) -eq 'fixture-pwsh.exe') "Matching $($script:architecture) MSI selected"
    }
    $env:PROCESSOR_ARCHITEW6432 = 'AMD64'
    $script:architecture = 'x64'
    foreach ($status in @('HashMismatch','NotSigned')) {
        $script:installed = $false
        $script:signatureStatus = $status
        $before = $script:msiRuns
        Assert-BootstrapFailure { Install-WAUPowerShell7 } 'signature validation failed'
        Assert-Bootstrap ($script:msiRuns -eq $before) 'Untrusted installer is never executed'
    }
    $script:signatureStatus = 'Valid'
    $script:signer = 'Other Publisher'
    Assert-BootstrapFailure { Install-WAUPowerShell7 } 'signature validation failed'
    $script:signer = 'Microsoft Corporation'
    $script:downloadFails = $true
    Assert-BootstrapFailure { Install-WAUPowerShell7 } 'download failure'
    $script:downloadFails = $false
    foreach ($case in @(@(1602,'cancelled'), @(1618,'busy'), @(1603,'code 1603'))) {
        $script:exitCode = $case[0]
        Assert-BootstrapFailure { Install-WAUPowerShell7 } $case[1]
        Assert-Bootstrap (-not [IO.Directory]::Exists($script:session)) 'Failed installation cleans staging'
    }
    $script:exitCode = 0
    $script:verifyFails = $true
    Assert-BootstrapFailure { Install-WAUPowerShell7 } 'could not be started'
    $script:verifyFails = $false
    $savedReleases = $script:releases
    $script:releases = @(@{tag_name='v7.7.0'; assets=@()})
    Assert-BootstrapFailure { Install-WAUPowerShell7 } 'could not be resolved'
    $script:releases = @(@{tag_name='v7.6.10'; assets=@()})
    Assert-BootstrapFailure { Install-WAUPowerShell7 } 'unavailable for x64'
    $script:releases = $savedReleases
    $env:PROCESSOR_ARCHITEW6432 = 'unknown'
    Assert-BootstrapFailure { Install-WAUPowerShell7 } 'Unsupported Windows architecture'
    $env:PROCESSOR_ARCHITEW6432 = 'AMD64'
    $script:admin = $false
    $script:cancelUac = $true
    Assert-BootstrapFailure { Initialize-WAUPowerShell7 } 'Administrator approval was cancelled'
    $script:cancelUac = $false
    Assert-Bootstrap ((Initialize-WAUPowerShell7) -eq 'fixture-pwsh.exe' -and $script:handoffs -eq 2) 'Missing prerequisite uses a bounded elevated handoff and is detected afterwards'
    $script:installed = $false
    $script:verifyFails = $true
    Assert-BootstrapFailure { Initialize-WAUPowerShell7 } 'PowerShell still missing'
    $script:verifyFails = $false
    $script:syncs = 0
    function Sync-WAUInstallation {
        param($InstallPath)
        if (-not $script:installed) { throw 'App update ran before prerequisite setup' }
        $script:syncs++
        [pscustomobject]@{Revision=('a' * 40)}
    }
    foreach ($updateOnly in @($false,$true)) {
        $script:installed = $false
        $before = $script:handoffs
        Invoke-WAULocalStart -InstallPath (Join-Path $testRoot 'cache') -OnlyUpdate:$updateOnly | Out-Null
        $expectedHandoffs = if ($updateOnly) { 1 } else { 2 }
        Assert-Bootstrap ($script:handoffs -eq $before + $expectedHandoffs) "Missing prerequisite is installed before update; update-only=$updateOnly"
    }
    Assert-Bootstrap ($script:syncs -eq 2) 'Both local entry points continue their update after prerequisite setup'
    "PASS: $script:checks PowerShell bootstrap assertions"
} finally {
    $parent = [IO.Path]::GetFullPath([IO.Path]::GetTempPath()).TrimEnd('\')
    $resolved = [IO.Path]::GetFullPath($testRoot)
    if ([IO.Path]::GetDirectoryName($resolved) -eq $parent -and [IO.Path]::GetFileName($resolved) -match '^WindowsAcolyte-PowerShellTest-[0-9a-f]{32}$' -and [IO.Directory]::Exists($resolved)) {
        [IO.Directory]::Delete($resolved, $true)
    }
}

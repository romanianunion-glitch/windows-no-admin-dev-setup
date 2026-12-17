[CmdletBinding()]
param(
    [switch]$SkipGit,
    [switch]$SkipNeovim,
    [switch]$NoPathUpdate,
    [string]$InstallRoot
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

if ($SkipGit -and $SkipNeovim) { throw 'Both tools were skipped. Remove one skip switch.' }
if (-not [Environment]::Is64BitOperatingSystem) { throw 'This release supports 64-bit Windows only.' }

if ([string]::IsNullOrWhiteSpace($InstallRoot)) {
    if (-not $env:LOCALAPPDATA) { throw 'LOCALAPPDATA is not defined for this user.' }
    $InstallRoot = Join-Path $env:LOCALAPPDATA 'Programs\NoAdminDevTools'
}
$InstallRoot = [IO.Path]::GetFullPath($InstallRoot)
$GitDir = Join-Path $InstallRoot 'Git'
$NeovimDir = Join-Path $InstallRoot 'Neovim'
$TempRoot = Join-Path ([IO.Path]::GetTempPath()) ('NoAdminDevSetup-' + [guid]::NewGuid().ToString('N'))

function Info([string]$Message) { Write-Host "[INFO] $Message" -ForegroundColor Cyan }
function Ok([string]$Message) { Write-Host "[ OK ] $Message" -ForegroundColor Green }
function Warn([string]$Message) { Write-Host "[WARN] $Message" -ForegroundColor Yellow }

function Get-ReleaseAsset {
    param([string]$ApiUrl, [scriptblock]$AssetFilter)
    $headers = @{
        Accept = 'application/vnd.github+json'
        'X-GitHub-Api-Version' = '2022-11-28'
        'User-Agent' = 'windows-no-admin-dev-setup'
    }
    $release = Invoke-RestMethod -Uri $ApiUrl -Headers $headers
    if ($release.prerelease -or $release.draft) { throw "Latest release is not stable: $($release.tag_name)" }
    $asset = $release.assets | Where-Object $AssetFilter | Select-Object -First 1
    if (-not $asset) { throw "No supported release archive found at $ApiUrl" }
    [pscustomobject]@{
        Tag = [string]$release.tag_name
        Name = [string]$asset.name
        Url = [string]$asset.browser_download_url
        Digest = [string]$asset.digest
    }
}

function Get-VerifiedArchive($Release) {
    $archive = Join-Path $TempRoot $Release.Name
    Info "Downloading $($Release.Name) ($($Release.Tag))..."
    Invoke-WebRequest -Uri $Release.Url -OutFile $archive
    if (-not (Test-Path -LiteralPath $archive -PathType Leaf) -or (Get-Item -LiteralPath $archive).Length -le 0) {
        throw "Download did not produce a valid archive: $($Release.Name)"
    }
    if ($Release.Digest -match '^sha256:([a-fA-F0-9]{64})$') {
        $expected = $Matches[1]
        $actual = (Get-FileHash -LiteralPath $archive -Algorithm SHA256).Hash
        if ($actual -ine $expected) { throw "SHA-256 mismatch for $($Release.Name). Archive rejected." }
        Ok 'Release SHA-256 digest verified.'
    } else {
        Warn 'No SHA-256 digest was published for this asset; relying on HTTPS transport.'
    }
    $archive
}

function Install-StagedDirectory {
    param([string]$StagedDirectory, [string]$Destination)
    $parent = Split-Path -Parent $Destination
    New-Item -ItemType Directory -Path $parent -Force | Out-Null
    $backup = "$Destination.backup-$([guid]::NewGuid().ToString('N'))"
    $hadPrevious = Test-Path -LiteralPath $Destination
    if ($hadPrevious) { Move-Item -LiteralPath $Destination -Destination $backup }
    try {
        Move-Item -LiteralPath $StagedDirectory -Destination $Destination
    } catch {
        if (Test-Path -LiteralPath $Destination) {
            Remove-Item -LiteralPath $Destination -Recurse -Force -ErrorAction SilentlyContinue
        }
        if ($hadPrevious -and (Test-Path -LiteralPath $backup)) {
            Move-Item -LiteralPath $backup -Destination $Destination
        }
        throw
    }
    if ($hadPrevious -and (Test-Path -LiteralPath $backup)) {
        try { Remove-Item -LiteralPath $backup -Recurse -Force }
        catch { Warn "Install succeeded, but old backup remains at $backup" }
    }
}

function Install-Git {
    Info 'Resolving the latest stable MinGit archive...'
    $release = Get-ReleaseAsset -ApiUrl 'https://api.github.com/repos/git-for-windows/git/releases/latest' -AssetFilter {
        $_.name -match '^MinGit-.*-64-bit\.zip$'
    }
    $archive = Get-VerifiedArchive $release
    $stage = Join-Path $TempRoot 'Git-staged'
    New-Item -ItemType Directory -Path $stage | Out-Null
    Expand-Archive -LiteralPath $archive -DestinationPath $stage -Force
    if (-not (Test-Path -LiteralPath (Join-Path $stage 'cmd\git.exe') -PathType Leaf)) {
        throw 'MinGit archive layout was not recognized; existing installation was left untouched.'
    }
    Install-StagedDirectory -StagedDirectory $stage -Destination $GitDir
    Ok "Git $($release.Tag) installed."
}

function Install-Neovim {
    Info 'Resolving the latest stable Neovim Windows archive...'
    $release = Get-ReleaseAsset -ApiUrl 'https://api.github.com/repos/neovim/neovim/releases/latest' -AssetFilter {
        $_.name -eq 'nvim-win64.zip'
    }
    $archive = Get-VerifiedArchive $release
    $stageRoot = Join-Path $TempRoot 'Neovim-extracted'
    $stage = Join-Path $TempRoot 'Neovim-staged'
    Expand-Archive -LiteralPath $archive -DestinationPath $stageRoot -Force
    $extracted = Join-Path $stageRoot 'nvim-win64'
    if (-not (Test-Path -LiteralPath (Join-Path $extracted 'bin\nvim.exe') -PathType Leaf)) {
        throw 'Neovim archive layout was not recognized; existing installation was left untouched.'
    }
    Move-Item -LiteralPath $extracted -Destination $stage
    Install-StagedDirectory -StagedDirectory $stage -Destination $NeovimDir
    Ok "Neovim $($release.Tag) installed."
}

function Add-UserPath([string[]]$Paths) {
    $separator = [IO.Path]::PathSeparator
    $userPath = [Environment]::GetEnvironmentVariable('Path', 'User')
    if ($null -eq $userPath) { $userPath = '' }
    $userEntries = @($userPath -split [regex]::Escape([string]$separator) | Where-Object { $_ })
    $processEntries = @(([Environment]::GetEnvironmentVariable('Path', 'Process')) -split [regex]::Escape([string]$separator) | Where-Object { $_ })

    foreach ($path in $Paths) {
        if (-not (Test-Path -LiteralPath $path -PathType Container)) { continue }
        $found = $false
        foreach ($entry in $userEntries) {
            if ($entry.TrimEnd('\') -ieq $path.TrimEnd('\')) { $found = $true; break }
        }
        if (-not $found) { $userEntries += $path }
        $found = $false
        foreach ($entry in $processEntries) {
            if ($entry.TrimEnd('\') -ieq $path.TrimEnd('\')) { $found = $true; break }
        }
        if (-not $found) { $processEntries += $path }
    }

    [Environment]::SetEnvironmentVariable('Path', ($processEntries -join $separator), 'Process')
    if ($NoPathUpdate) {
        Info 'Persistent user PATH update skipped; this terminal session has been updated.'
        return
    }
    try {
        [Environment]::SetEnvironmentVariable('Path', ($userEntries -join $separator), 'User')
        Ok 'Updated current user PATH (not machine PATH). Open a new terminal to inherit it.'
    } catch {
        Warn "Could not persist user PATH: $($_.Exception.Message)"
        Warn 'Add these directories to your user PATH manually if permitted:'
        $Paths | ForEach-Object { Write-Host "  $_" }
    }
}

try {
    try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 } catch { }
    New-Item -ItemType Directory -Path $TempRoot -Force | Out-Null
    New-Item -ItemType Directory -Path $InstallRoot -Force | Out-Null
    if (-not $SkipGit) { Install-Git }
    if (-not $SkipNeovim) { Install-Neovim }

    $paths = @()
    if (-not $SkipGit) { $paths += (Join-Path $GitDir 'cmd') }
    if (-not $SkipNeovim) { $paths += (Join-Path $NeovimDir 'bin') }
    Add-UserPath $paths

    Write-Host ''
    if (-not $SkipGit) { & (Join-Path $GitDir 'cmd\git.exe') --version }
    if (-not $SkipNeovim) { & (Join-Path $NeovimDir 'bin\nvim.exe') --version | Select-Object -First 1 }
    Ok 'Setup completed without administrator elevation.'
    $global:LASTEXITCODE = 0
} catch {
    Write-Host "[FAIL] $($_.Exception.Message)" -ForegroundColor Red
    $global:LASTEXITCODE = 1
} finally {
    if (Test-Path -LiteralPath $TempRoot) {
        Remove-Item -LiteralPath $TempRoot -Recurse -Force -ErrorAction SilentlyContinue
    }
}

[CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'Medium')]
param([string]$InstallRoot)

$ErrorActionPreference = 'Stop'
if ([string]::IsNullOrWhiteSpace($InstallRoot)) {
    if (-not $env:LOCALAPPDATA) { throw 'LOCALAPPDATA is not defined.' }
    $InstallRoot = Join-Path $env:LOCALAPPDATA 'Programs\NoAdminDevTools'
}
$InstallRoot = [IO.Path]::GetFullPath($InstallRoot)

if (-not (Test-Path -LiteralPath $InstallRoot -PathType Container)) {
    Write-Host "Nothing to remove at $InstallRoot"
    exit 0
}

$separator = [IO.Path]::PathSeparator
$userPath = [Environment]::GetEnvironmentVariable('Path', 'User')
$entries = @($userPath -split [regex]::Escape([string]$separator) | Where-Object { $_ })
$managed = @((Join-Path $InstallRoot 'Git\cmd'), (Join-Path $InstallRoot 'Neovim\bin'))
$remaining = @($entries | Where-Object {
    $candidate = $_.TrimEnd('\')
    -not ($managed | Where-Object { $candidate -ieq $_.TrimEnd('\') })
})

if ($PSCmdlet.ShouldProcess($InstallRoot, 'Remove tool bundle and managed user PATH entries')) {
    Remove-Item -LiteralPath $InstallRoot -Recurse -Force
    [Environment]::SetEnvironmentVariable('Path', ($remaining -join $separator), 'User')
    Write-Host 'Removed tool bundle and exact managed user PATH entries.' -ForegroundColor Green
    Write-Host 'Your Neovim configuration and user data were not targeted.'
}

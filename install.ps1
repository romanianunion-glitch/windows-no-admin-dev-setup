[CmdletBinding()]
param(
    [switch]$SkipGit,
    [switch]$SkipNeovim,
    [switch]$NoPathUpdate,
    [string]$InstallRoot
)

$ErrorActionPreference = 'Stop'
$installer = Join-Path $PSScriptRoot 'scripts\Install-Tools.ps1'
if (-not (Test-Path -LiteralPath $installer -PathType Leaf)) {
    throw "Installer implementation not found: $installer"
}

& $installer @PSBoundParameters
exit $LASTEXITCODE

# Manual Windows test plan

Run these checks on a disposable standard-user Windows account or a machine where you are authorized to test. This project has not yet been validated on every supported Windows/PowerShell version.

## Environment

- [ ] Windows 10/11 x64
- [ ] Windows PowerShell 5.1
- [ ] PowerShell 7+
- [ ] Standard user account (no elevation)

## Install

- [ ] Run `./install.ps1` from an extracted ZIP.
- [ ] Confirm files install under `%LOCALAPPDATA%\Programs\NoAdminDevTools`.
- [ ] Confirm `git --version` and `nvim --version` work in the same terminal.
- [ ] Open a new terminal and confirm both commands resolve through user PATH.
- [ ] Confirm machine PATH is unchanged.
- [ ] Confirm no UAC prompt appears.

## Options

- [ ] `./install.ps1 -SkipGit` installs only Neovim.
- [ ] `./install.ps1 -SkipNeovim` installs only Git.
- [ ] `./install.ps1 -NoPathUpdate` leaves persistent user PATH unchanged.
- [ ] `./install.ps1 -InstallRoot "$env:USERPROFILE\Tools"` uses the requested root.
- [ ] Both skip switches fail with a clear message.

## Update and recovery

- [ ] Run installer a second time and confirm clean replacement.
- [ ] Test with a corrupt archive and confirm existing installation is preserved.
- [ ] Confirm temporary staging folders are cleaned up.

## Uninstall

- [ ] Run `./uninstall.ps1 -WhatIf` and confirm no changes occur.
- [ ] Run `./uninstall.ps1` and confirm only the bundle and exact managed PATH entries are removed.
- [ ] Confirm `%LOCALAPPDATA%\nvim` and unrelated user PATH entries remain untouched.

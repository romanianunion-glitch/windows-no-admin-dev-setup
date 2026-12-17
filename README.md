# Windows No-Admin Dev Setup

A reviewable bootstrapper for installing **Git** and **Neovim** on Windows without administrator privileges.

It downloads official release archives and installs them under the current user's profile. It does not elevate, modify the machine-wide PATH, write to protected system directories, or bypass school/work device controls.

> **Status:** early release. Designed for Windows PowerShell 5.1 and PowerShell 7+, but it still needs testing on the target Windows device before being relied on.

## What it installs

| Tool | Distribution | Default location | PATH entry |
|---|---|---|---|
| Git | MinGit (Git for Windows) | `%LOCALAPPDATA%\Programs\NoAdminDevTools\Git` | `...\Git\cmd` |
| Neovim | Official Windows ZIP | `%LOCALAPPDATA%\Programs\NoAdminDevTools\Neovim` | `...\Neovim\bin` |

MinGit provides Git command-line tools. It does **not** include Git Bash.

## Requirements

- Windows 10/11, 64-bit
- Windows PowerShell 5.1 or PowerShell 7+
- Internet access to GitHub release APIs and download hosts
- Permission under the device's existing policy to run scripts and portable applications

No administrator account is required. A school/work policy may still block scripts, downloads, applications, or user PATH changes. Do not try to evade those controls; ask the device administrator for an approved method.

## Quick start

1. Download this repository using **Code → Download ZIP** and extract it.
2. Open PowerShell in the extracted folder.
3. Review `install.ps1` and `scripts/Install-Tools.ps1`.
4. Run:

   ```powershell
   .\install.ps1
   ```

5. Open a new terminal and verify:

   ```powershell
   git --version
   nvim --version
   ```

## Options

Install only one tool:

```powershell
.\install.ps1 -SkipGit
.\install.ps1 -SkipNeovim
```

Choose another writable install directory:

```powershell
.\install.ps1 -InstallRoot "$env:USERPROFILE\Tools"
```

Skip persistent user PATH changes:

```powershell
.\install.ps1 -NoPathUpdate
```

With `-NoPathUpdate`, tools are available in the current PowerShell session only. To use them later, add the printed directories to your user PATH through normal Windows account settings, if permitted.

## Layout

```text
.
├── install.ps1
├── uninstall.ps1
├── scripts/
│   └── Install-Tools.ps1
├── docs/
│   └── SECURITY.md
└── tests/
    └── Manual-Test-Plan.md
```

## Use a Neovim configuration separately

This project installs the programs, not a Neovim configuration. Clone the configuration you choose separately:

```powershell
git clone https://github.com/USERNAME/REPOSITORY.git "$env:LOCALAPPDATA\nvim"
nvim
```

It does not clone, overwrite, or modify any configuration automatically.

## Updating

Run the installer again. It stages each archive before replacing the existing tool directory. If replacement fails, it attempts to restore the previous installation.

## Uninstall

```powershell
.\uninstall.ps1
```

For a custom install root, pass the same root:

```powershell
.\uninstall.ps1 -InstallRoot "$env:USERPROFILE\Tools"
```

The uninstaller removes only this bundle and its exact Git/Neovim user PATH entries. It does not remove `%LOCALAPPDATA%\nvim`, plugins, caches, or personal files. Use `-WhatIf` to preview.

## Scope

The first release intentionally focuses on Git + Neovim. Future tools such as Rust, Python, or Node.js should be added as separate, documented installers with official sources and verification steps—not silently bundled into this script.

## Security

See [docs/SECURITY.md](docs/SECURITY.md). Review scripts before running them.

## License

MIT. See [LICENSE](LICENSE).

# Security model

## What the installer does

- Uses the official GitHub release APIs for `git-for-windows/git` and `neovim/neovim`.
- Downloads release ZIP archives and extracts them under a user-writable directory.
- Verifies an asset's SHA-256 digest when GitHub supplies one in release metadata.
- Adds only selected tool directories to the current user's PATH, unless `-NoPathUpdate` is used.
- Stages archives before replacing existing tool directories.

## What it does not do

- Request administrator elevation or modify machine-wide environment variables.
- Change execution policy, disable security controls, or bypass UAC, AppLocker, WDAC, or endpoint protection.
- Install services, scheduled tasks, drivers, shell extensions, or machine-wide settings.
- Download a Neovim configuration or run arbitrary post-install commands.

## Trust and review

The release API and archive download require network access. Review scripts before execution and verify that the release repositories and asset names are the expected official projects. A GitHub-provided digest is checked when available; if no digest is published, the script warns and relies on HTTPS transport. This is not a substitute for independent signature verification.

Portable applications can still be prohibited by managed-device policy. If a device blocks this workflow, use an administrator-approved installation route rather than attempting to work around the restriction.

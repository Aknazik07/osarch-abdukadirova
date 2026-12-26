# Lab 11 + 12 — Onboarding

## How to run it

* Linux (bash): `./scripts/tool.sh disk`, `./scripts/tool.sh users`, `./scripts/tool.sh check dabenova`, `sudo ./scripts/tool.sh newuser dabenova`, `./scripts/tool.sh -h`.
* Windows (PowerShell, Administrator): `.\scripts\tool.ps1 -Action Disk`, `.\scripts\tool.ps1 -Action Users`, `.\scripts\tool.ps1 -Action Check -UserName dabenova`, `.\scripts\tool.ps1 -Action NewUser -UserName dabenova`, `Get-Help .\scripts\tool.ps1 -Examples`.

## End state

| Item | Linux | Windows | Why |
| :--- | :--- | :--- | :--- |
| Account | dabenova | dabenova | Target employee account created by the tool |
| Groups | its own group + staff | Users + staff | staff for department access; Users for standard local permissions |
| Administrator rights | not in sudo | not in Administrators | Least privilege |
| Home directory | /home/dabenova, mode 750 | — (created at first logon) | Private home directory on Linux |
| Password | set by you, must be changed at first login | set by admin, must be changed at first sign-in | Force password rotation on first sign-in |

## Which shell was easier

* Disk: `df -h` in bash printed a compact table in one shot, whereas `Get-PSDrive` output required more scrolling.
* Users: both `who` and `quser` worked fast, with `who` slightly cleaner to parse in scripts.
* Check: `id "$user"` in bash showed groups on one line; in PowerShell I had to read them from `net user` output.
* NewUser: `useradd -m -s /bin/bash -G staff` in bash was fewer steps, whereas PowerShell required `Microsoft.PowerShell.LocalAccounts` compatibility and explicit group assignments.

## What did not work the first time

* Extracting the archive created a nested `lab11-12-onboarding` folder that had to be flattened.
* Calling `Stop-Transcript` twice threw an error after transcription had already stopped.

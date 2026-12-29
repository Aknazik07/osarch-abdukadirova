# Runbook — Onboarding & Offboarding (Ticket 5)

Use this guide at 09:00 on day one. **Never delete** accounts of people who left; disable them instead.

## 1. Before you start (checks)
* **Linux:** run from the folder containing `onboard.sh` and `offboard.sh` (`chmod +x *.sh` if needed).
* **Windows:** open **PowerShell as Administrator**.
* **Duplicate rule:** if an account already exists, both onboarding scripts refuse and make no changes.

## 2. Linux (bash)
* **Check before:** `id <user>; ls -ld /home/<user> 2>/dev/null || true`
* **Onboard (new starter):** `sudo ./onboard.sh <username> [primary_group]`
  * Creates home directory, locks password, appends UTC timestamp to `/var/log/employee-lifecycle.log` (or custom `LOG_FILE`).
* **Offboard (leaver):** `sudo ./offboard.sh <username>`
  * Locks login (`nologin`), clears supplementary groups, keeps home directory, logs UTC timestamp.
* **Check after:** `id <user>; tail -n 5 /var/log/employee-lifecycle.log`

## 3. Windows (PowerShell — Administrator)
* **Check before:** `Get-LocalUser -Name <user> -ErrorAction SilentlyContinue`
* **Onboard (new starter):** `.\New-Employee.ps1 -Username <name> -FullName "<Full Name>" [-GroupName <group>]`
  * Creates a disabled local account, optionally adds to a local group, logs UTC timestamp to `C:\ProgramData\EmployeeLifecycle\employee-lifecycle.log`.
* **Offboard (leaver):** `.\Remove-Employee.ps1 -Username <name>`
  * Disables account, removes membership from non-`Users` local groups, preserves `C:\Users\<name>`, logs UTC timestamp.
* **Check after:** `Get-LocalUser -Name <name> | Format-List Name,Enabled; Get-Content C:\ProgramData\EmployeeLifecycle\employee-lifecycle.log -Tail 5`

## 4. Example batch (3 leavers, 2 starters)
* Replace `<leaver1..3>` and `<starter1..2>` with approved usernames/test accounts before running.
* Run `offboard.sh` / `Remove-Employee.ps1` for the 3 leavers, then `onboard.sh` / `New-Employee.ps1` for the 2 starters.

## 5. Evidence to save
* `evidence/shellcheck-clean.txt` — `shellcheck scripts/onboard.sh scripts/offboard.sh` (must be empty / 0 findings).
* `evidence/before-after-linux.txt` & `evidence/before-after-windows.txt` — state before/after + log lines.
* `evidence/duplicate-user-refusal.txt` — refusal output when onboarding an existing user on both OSes.

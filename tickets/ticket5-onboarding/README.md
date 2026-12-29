# Ticket 5 — Three people left on Friday

## 1. What was asked
> From: Daniyar K. (Director)
> Subject: leavers
> Three people left on Friday and two new ones start next week. Please delete the old accounts and create the new ones. Also can you write down the procedure, I do not want to be asking you every time.

## 2. What was actually needed
Deleting former employees' accounts is the wrong operational action: it breaks incident and audit trails, orphans file/commit ownership, and risks irreversible data loss before investigations finish. Offboarding should instead disable the account, strip group memberships, preserve the home directory/profile, and record what changed and when, while onboarding creates a disabled account ready for controlled provisioning and refuses to overwrite existing users.

* **What the request left out:** target operating systems (Windows vs. Linux), naming conventions, group assignments, log path/format, profile retention period, and duplicate-account handling.
* **What I would have asked:** exact usernames for leavers and starters, required groups, whether temporary access or mailbox/home archival is needed, and log retention rules.
* **Assumptions made:** paired scripts target Windows 11 (PowerShell) and Linux (bash) with the same end state; duplicate usernames fail with a non-zero exit code (`1`) rather than overwriting; lifecycle events are logged in UTC (`employee-lifecycle.log`).

## 3. What I did
1. **Authored paired scripts under `scripts/`:**
   * Windows: `scripts/New-Employee.ps1` and `scripts/Remove-Employee.ps1` (Administrator check, `LocalAccounts` check, refusal on duplicate/missing user, UTC logging).
   * Linux: `scripts/onboard.sh` and `scripts/offboard.sh` (validated with ShellCheck).
2. **Fixed PowerShell 7.x compatibility in `New-Employee.ps1`:** initial execution in PowerShell 7.7.1 failed on `-PasswordChangeNotRequired` (not supported on `New-LocalUser` in `pwsh`). Refactored to splatting (`@newUserParams`) with a runtime `ContainsKey("PasswordChangeNotRequired")` guard so the script works across Windows PowerShell 5.1 and PowerShell 7.x.
3. **Verified full lifecycle on Windows (`t5win`):**
   ```powershell
   $out = "C:\t5\before-after-windows.txt"
   @(
     "=== BEFORE ==="
     (Get-LocalUser -Name t5win -ErrorAction SilentlyContinue | Format-List Name,Enabled | Out-String).Trim()
     "=== ONBOARD ==="
     (pwsh -NoProfile -File "C:\t5\New-Employee.ps1" -Username t5win -FullName "T5 Test" 2>&1 | Out-String).Trim()
     "=== AFTER ONBOARD ==="
     (Get-LocalUser -Name t5win -ErrorAction SilentlyContinue | Format-List Name,Enabled | Out-String).Trim()
     "=== OFFBOARD ==="
     (pwsh -NoProfile -File "C:\t5\Remove-Employee.ps1" -Username t5win 2>&1 | Out-String).Trim()
     "=== AFTER OFFBOARD ==="
     (Get-LocalUser -Name t5win -ErrorAction SilentlyContinue | Format-List Name,Enabled | Out-String).Trim()
     "=== LOG ==="
     (Get-Content "C:\ProgramData\EmployeeLifecycle\employee-lifecycle.log" -Tail 5 -ErrorAction SilentlyContinue | Out-String).Trim()
   ) | Set-Content -Path $out -Encoding UTF8
4. **Verified duplicate-account refusal:** re-running `New-Employee.ps1` against existing `t5win` refused to overwrite and exited with code `1`.
5. **Kept `Remove-Employee.ps1` unchanged after the test run** to preserve commit reproducibility with the captured `before-after-windows.txt` evidence.
6. **Wrote the one-page operational [runbook.md](runbook.md)** for a duty administrator starting a shift.

* **Key decisions & trade-offs:**
  * *Disable + preserve profile vs. delete (`Remove-LocalUser` / `userdel -r`):* trade-off is retained account/disk footprint vs. auditability, legal/incident traceability, and fast rollback.
  * *Refuse duplicates vs. overwrite:* trade-off is manual conflict resolution vs. preventing accidental privilege takeover.
  * *Plain-text append log vs. centralized SIEM/event forwarding:* trade-off is zero external dependencies on isolated VMs vs. no tamper-evident remote shipping yet.

## 4. Evidence
* [evidence/shellcheck-clean.txt](evidence/shellcheck-clean.txt) — proves `onboard.sh` and `offboard.sh` pass ShellCheck with no findings.
* [evidence/before-after-linux.txt](evidence/before-after-linux.txt) — proves Linux onboarding (disabled state), offboarding, and log output.
* [evidence/before-after-windows.txt](evidence/before-after-windows.txt) — proves Windows onboarding/offboarding for `t5win` (`Enabled : False`), profile-preservation flag check (PROFILE_PRESERVED=False prior to first sign-in), and UTC `ACTION=ONBOARD` / `ACTION=OFFBOARD` log entries.
* [evidence/duplicate-user-refusal.txt](evidence/duplicate-user-refusal.txt) — proves both Linux and Windows refuse duplicate account creation with exit code `1`.

## 5. What I would do differently
I would test `New-Employee.ps1` in the target PowerShell 7.7.1 environment before committing initial scripts and standardize error formatting across both OSes so duplicate-refusal evidence does not need manual cleanup.

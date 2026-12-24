# Ticket 4 — HR sent a spreadsheet and it is a disaster

## 1. What was asked
> From: Aliya B. (HR)
> Subject: staff list
>
> Attached is our staff list. I need it by department with totals, and some people are in there twice I think. Also the names look strange in some places. Could you just clean it up? We will need this every month from now on.

## 2. What was actually needed
- **What the request left out:** A duplicate-resolution rule (which record wins when emails collide), a definition of "strange names", a rule for invalid dates (for example, `31.02.2023`) and missing required fields, strict department mapping rules (including how unknown spellings like `hr` should be handled), and the exact export schema.
- **Where the request was wrong:** Treating this as a one-off spreadsheet cleanup ("just clean it up") contradicts "every month from now on" — it requires a parameterized, repeatable script with clear errors, non-zero exit codes, and summary verification before export.
- **What I would have asked:** Which record to keep on duplicate emails, whether invalid/incomplete rows should be quarantined or kept with a flag, and the canonical department list (including explicit handling for `HR` / `Human Resources`).
- **What I assumed instead:** Deduplicated case-insensitively by `Email` (keeping the first occurrence), normalized known department aliases (`FIN` -> `Finance`, `I.T.`/`IT` -> `Information Technology`, `Ops` -> `Operations`, `HR`/`Human Resources` -> `Human Resources`), typed `$formats` as `[string[]]` for `[DateTime]::TryParseExact` with `InvariantCulture` so valid dates normalize to `yyyy-MM-dd`, flagged unknown/missing departments instead of guessing via title case, and kept unrepairable/incomplete rows in `staff-clean.csv` with `Status=FLAGGED` and explicit `Issues`.

## 3. What I did
1. Placed the unmodified source CSV in `input/staff-raw.csv`.
2. Updated parameterized `Build-StaffReport.ps1`: typed `$formats` as `[string[]]` so date parsing works in .NET/PowerShell 7, added explicit `hr` -> `Human Resources` mapping without falling through to title-case guessing for unknown departments, removed obsolete `-NoTypeInformation` warnings where applicable, and kept `Test-Path` validation (`exit 1`, no stack trace).
3. Re-ran the script and regenerated `output/staff-clean.csv` and `output/staff-report.html` (`rows_in=47`, `duplicates_removed=5`, `flagged_unrepairable=4`, `clean_exported=42`, with `Human Resources` unified at 7 staff and no 42/42 false flagging).
4. Refreshed `evidence/get-help-output.txt`, `evidence/missing-file-error.txt`, and `evidence/run-on-another-machine.txt` with `Proof:` headers and text output.
- **Decision & trade-off:** Kept the 4 unrepairable/incomplete rows (`1042`, `1039`, `1041`, `1040`) in `staff-clean.csv` as `FLAGGED` with explicit `Issues` instead of dropping them silently, and mapped unknown departments to `Unknown`/flagged rather than guessing. Alternative: drop invalid rows or guess department names via title case. Trade-off: preserving flagged rows maintains an audit trail for HR and prevents silent data corruption, while requiring downstream consumers to filter by `Status` / `Issues`.
- **AI assistance note:** Used an AI assistant (Gemini in Chrome) to help diagnose the `[string[]]$formats` and `HR` mapping issues after feedback, format `evidence/` captures, and align `README.md` with the rubric.

## 4. Evidence
- [evidence/get-help-output.txt](evidence/get-help-output.txt) — Proves updated comment-based help and `Get-Help -Full` match the current `Build-StaffReport.ps1` behavior.
- [evidence/missing-file-error.txt](evidence/missing-file-error.txt) — Proves a missing input file prints a clear error message (`ERROR: Input file not found: ...`) and exits with `ExitCode=1`.
- [evidence/run-on-another-machine.txt](evidence/run-on-another-machine.txt) — Proves the re-run after fixes produces `Summary: rows_in=47, duplicates_removed=5, flagged_unrepairable=4, clean_exported=42` (verify/note whether the capture was taken on a partner machine vs. local author path).

## 5. What I would do differently
Check the summary line (`flagged_unrepairable` vs. `clean_exported`) and department totals before every commit, export a separate `flagged-rows.csv` alongside `staff-clean.csv`, and add an automated smoke test (including missing-file exit code and `yyyy-MM-dd` date checks) so regressions are caught before submission.

```powershell
pwsh -File .\Build-StaffReport.ps1 -InputPath .\input\staff-raw.csv -OutputDir .\output

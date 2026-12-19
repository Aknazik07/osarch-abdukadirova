# Ticket 4 — HR sent a spreadsheet and it is a disaster

## 1. What was asked
> From: Aliya B. (HR)
> Subject: staff list
>
> Attached is our staff list. I need it by department with totals, and some people are in there twice I think. Also the names look strange in some places. Could you just clean it up? We will need this every month from now on.

## 2. What was actually needed
- **What the request left out:** A duplicate-resolution rule (which record wins when emails collide), a definition of "strange names", a rule for invalid dates (for example, `31.02.2023`) and missing required fields, and the exact export schema.
- **Where the request was wrong:** Treating this as a one-off spreadsheet cleanup ("just clean it up") contradicts "every month from now on" — it requires a parameterized, repeatable script with clear errors and non-zero exit codes.
- **What I would have asked:** Which record to keep on duplicate emails, whether invalid/incomplete rows should be quarantined or kept with a flag, and the canonical department list.
- **What I assumed instead:** Deduplicated case-insensitively by `Email` (keeping the first occurrence), normalized department aliases (`FIN` -> `Finance`, `I.T.`/`IT` -> `Information Technology`, `Ops` -> `Operations`), parsed dates with `InvariantCulture`, and kept unrepairable/incomplete rows in `staff-clean.csv` with `Status=FLAGGED` instead of dropping them silently.

## 3. What I did
1. Placed the unmodified source CSV in `input/staff-raw.csv`.
2. Implemented parameterized `Build-StaffReport.ps1` with comment-based help, `Test-Path` validation (`exit 1`, no stack trace), normalization, deduplication, flagging, console summary, `staff-clean.csv`, and `staff-report.html`.
3. Ran the script locally and uploaded outputs to `output/`.
4. Collected `Get-Help`, missing-file error, and partner-machine execution evidence in `evidence/`.

```powershell
pwsh -File .\Build-StaffReport.ps1 -InputPath .\input\staff-raw.csv -OutputDir .\output
```
- **Decision & trade-off:** Kept rows with invalid dates or missing fields in `staff-clean.csv` marked as `FLAGGED` instead of dropping them silently. Alternative: drop invalid rows before export. Trade-off: preserving flagged rows keeps an audit trail for HR so nothing disappears silently, while requiring consumers to filter by `Status` for strict payroll exports.
- **AI assistance note:** Used an AI assistant (Gemini in Chrome) to draft the 5-section report structure, clarify rubric requirements, and format partner test instructions so the workflow stayed aligned with the brief.

## 4. Evidence
- [evidence/get-help-output.txt](evidence/get-help-output.txt) — Proves comment-based help and `Get-Help -Full` work on `Build-StaffReport.ps1`.
- [evidence/missing-file-error.txt](evidence/missing-file-error.txt) — Proves a missing input file prints a clear message without a stack trace and exits with code `1`.
- [evidence/run-on-another-machine.txt](evidence/run-on-another-machine.txt) — Proves the script reproduces on a partner's machine without author-local paths (`EXIT_CODE=0`).

## 5. What I would do differently
Export a separate `flagged-rows.csv` alongside `staff-clean.csv` and add explicit email/currency validation so monthly HR runs separate clean records from rows needing manual review.

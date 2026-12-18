# Lab 10 - The fleet report

## How to run it
- Requirements: PowerShell 7 (`pwsh`, Windows, Linux, or macOS) and input files in `labs/lab10-pipeline/input/` (`staff.csv` with your hostname in row `E1001`, and `inventory.csv`).
- Command (from any folder, e.g. `$HOME`):
  `pwsh -NoProfile -Command "& '<path-to-repo>\labs\lab10-pipeline\scripts\Get-FleetReport.ps1'"`

## What was wrong with the input
| Problem | How I found it | Rows | What the script does |
| :--- | :--- | :--- | :--- |
| Duplicate `EmployeeId` after normalizing case/whitespace | `Group-Object` on `EmployeeId` | 2 removed | Keeps the first record and counts duplicates |
| Inconsistent department casing and spellings (`IT`, `it`, `I.T.`, `Information Technology`, `FIN`, `Finance`, `finance`, `Human Resources`, `sales`, blank) | `Group-Object Department -CaseSensitive` | 13 groups (1 blank) | Maps known values to `IT`, `Finance`, `HR`, `Sales`, `Logistics`; flags missing/unknown values |
| Missing required fields or `Hostname` (`EmployeeId`, `Department`, `Hostname`) | `Where-Object` with `[string]::IsNullOrWhiteSpace` | 3 rows in audit (part of 6 total flagged) | Keeps rows in output with `FLAGGED` and reason in `Issue` |
| Non-ISO / ambiguous / impossible `HireDate` (`dd.MM.yyyy`, `03/04/2023`, `2023-02-30`) | `Group-Object HireDate` & `TryParseExact` | 2 date issues (1 also has `no machine report`, total flagged = 6) | Normalizes `yyyy-MM-dd` and `dd.MM.yyyy` to `yyyy-MM-dd`; flags others |
| Missing machine report on `Hostname` join | Join against `inventory.csv` + live machine object | 3 rows with `no machine report` (including overlaps) | Keeps rows in output and lists unowned machines separately |

## Rows
- **Rows in:** 25
- **Duplicates removed:** 2
- **Rows flagged:** 6
- **Rows OK:** 17
- **Check:** `25 = 17 + 6 + 2`

## What did not work the first time
- Cloning the full repository on Windows hit invalid legacy filenames in unrelated folders (for example `tickets/review/feedback-from-<Baiduisen>.md`), so `git reset` / `git checkout` could not restore the working tree cleanly.
- The first script run reported `OK=0` and `Flagged=23` because the date-parsing block needed cleanup/re-write and UTF-8 BOM handling before `Export-Csv`.

## Challenges

| # | challenge | command | time |
| --- | --- | --- | --- |
| 01 | Print current working directory | cd | 11/29/2026 1:43 AM |
| 02 | Display hostname and current user | hostname & whoami | 11/29/2026 1:45 AM |
| 03 | Create directories under C:\dojo | mkdir C:\dojo\logs\old C:\dojo\backup | 11/29/2026 1:50 AM |
| 04 | Prepare working directory and list items under C:\dojo | cd /d C:\dojo & dir /b | 11/29/2026 1:50 AM |
| 05 | Locate ping.exe executable | where ping | 11/29/2026 1:51 AM |
| 06 | Inspect IPv4, Default Gateway, and DNS settings | ipconfig /all \| findstr /i "IPv4 Default Gateway DNS" | 11/29/2026 1:53 AM |
| 07 | Inspect process list and count lines in procs.txt | tasklist > C:\dojo\procs.txt & find /c /v "" C:\dojo\procs.txt | 11/29/2026 1:54 AM |
| 08 | Filter WARN entries in app.log (case-insensitive) | findstr /i "warn" C:\dojo\logs\app.log | 11/29/2026 1:54 AM |
| 09 | Find ERROR lines in app.log | findstr "ERROR" C:\dojo\logs\app.log | 11/29/2026 1:55 AM |
| 10 | Count non-INFO lines in app.log | findstr /v /c:"INFO" C:\dojo\logs\app.log \| find /c /v "" | 11/29/2026 1:56 AM |
| 11 | Copy app.log to backup and verify byte sizes | copy C:\dojo\logs\app.log C:\dojo\backup\ & dir /-c C:\dojo\logs\app.log C:\dojo\backup\app.log | 11/29/2026 1:58 AM |
| 12 | Redirect stderr to errors.txt and print contents | dir C:\nothing-here 2>C:\dojo\errors.txt & type C:\dojo\errors.txt | 11/29/2026 2:00 AM |
| 13 | Verify gateway reachability | ping -n 1 192.168.100.2 | 11/29/2026 2:00 AM |
| 14 | Case-insensitive search with line numbers for user1 | findstr /i /n "user1" C:\dojo\logs\app.log | 11/29/2026 2:01 AM |
| 15 | Sort scores.txt in descending order | sort /r C:\dojo\scores.txt | 11/29/2026 2:02 AM |
| 16 | List processes with working set over 50 MB in PowerShell | powershell -NoProfile -Command "Get-Process \| Where-Object { $_.WorkingSet64 -gt 50MB } \Vert{} Select-Object Name, Id, @{N='MB';E={[math]::Round($_.WorkingSet64/1MB,1)}} \| Format-Table -AutoSize" | 11/29/2026 1:03 AM |
| 17 | Check listening TCP port 135 and svchost.exe processes | netstat -ano \| findstr "135" & tasklist /fi "imagename eq svchost.exe" | 11/29/2026 1:04 AM – 2:08 AM |
| 18 | Add 127.0.0.1 dojo.test to hosts (as Administrator), test ping, clean up entry, and re-test | echo 127.0.0.1 dojo.test>>C:\Windows\System32\drivers\etc\hosts & ping -n 1 dojo.test & powershell -NoProfile -Command "(Get-Content C:\Windows\System32\drivers\etc\hosts \| Where-Object { $_ -notmatch 'dojo\.test' }) \| Set-Content C:\Windows\System32\drivers\etc\hosts" & ping -n 1 dojo.test | 11/29/2026 2:13 AM |
| 19 | Recursively list files and sizes under C:\dojo | powershell -NoProfile -Command "Get-ChildItem -Path C:\dojo -Recurse -File \| Select-Object FullName, Length \| Format-Table -AutoSize" | 11/29/2026 2:09 AM |
| 20 | Mirror C:\dojo\logs to C:\dojo\backup\logs, write robocopy.log, and capture %ERRORLEVEL% on separate lines (1, 2, 0) | robocopy C:\dojo\logs C:\dojo\backup\logs /MIR /LOG:C:\dojo\robocopy.log + separate echo %ERRORLEVEL% (1, 2, 0) | 11/29/2026 2:15 AM – 2:16 AM |

## Notes
- #18 (Administrator privileges): Updating C:\Windows\System32\drivers\etc\hosts and removing the dojo.test entry via PowerShell requires an elevated Administrator: Command Prompt window; running without elevation results in Access is denied. / UnauthorizedAccessException. In the run, ping -n 1 dojo.test resolved to 127.0.0.1 (<1ms, TTL=128), and after cleanup ping -n 1 dojo.test reported that the host could not be found
- **#20 (robocopy exit codes):** Running robocopy and echo %ERRORLEVEL% as separate commands recorded exit code 0 on the initial run, 1 after adding extra.txt (2:15 AM), 2 after deleting extra.txt (2:16 AM), and 0 when re-running with no changes (2:16 AM), with logs written to C:\dojo\robocopy.log and evidence/output-all-challenges.txt
- Evidence: Consolidated output is stored in evidence/output-all-challenges.txt, and per-challenge screenshots are stored in evidence/screenshots/

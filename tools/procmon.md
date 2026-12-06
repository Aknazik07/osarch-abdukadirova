# Process Monitor — why the app really failed

Presented: week 12, Abdukadyr Aknazik / Bayduisen Aimaral

## The problem

The app says Error: initialization failed and exits. Event Viewer is empty.
The message names no file, no key, no reason.

## What we showed

Procmon filter: Process Name is cmd.exe, Result is NAME NOT FOUND.

One line: CreateFile C:\demo\settings.ini — NAME NOT FOUND.
Created the file, ran again: App started OK.
CreateFile, ReadFile, CloseFile — all SUCCESS.

## When to reach for it

When an error tells you nothing and you need to see which file, registry key
or DLL (dynamic link library) the process tried to open. If the error is clear or already logged,
Get-WinEvent is faster. Always filter first: unfiltered capture is millions
of events.

## Installing

- Windows: winget install Microsoft.Sysinternals.ProcessMonitor
- Linux: ProcMon for Linux (Microsoft repo), or strace -e trace=file 

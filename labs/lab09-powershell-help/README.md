# Lab 9 — The help-system scavenger hunt

Pair: Driver first half: Machine; second half: Aknazik

## What I did
I completed all 15 questions using PowerShell's built-in help system, then explored equivalent commands for Q1, Q7, and Q13 in CMD.

### Q1
Answer: Stop-Service cmdlet with the -Force parameter.
Path: Get-Command *service* → Get-Command *Service* -Parameter *force* → Get-Help Stop-Service -Parameter * → Stop-Service -Name "Spooler" -Force -WhatIf

### Q2
Answer: Get-Command -Noun Process
Path: Get-Help Get-Command -Parameter * → Get-Command -Noun Process

### Q3
Answer: -Recurse traverses subdirectories, while -Depth restricts how many folder levels are searched.
Path: Get-Help Get-ChildItem -Parameter * → Get-ChildItem -Recurse -Depth 1

### Q4
Answer: Get-ChildItem -Attributes Hidden
Path: Get-Help Get-ChildItem -Parameter * → Get-ChildItem -Attributes Hidden

### Q5
Answer: Where-Object, ForEach-Object, and Sort-Object.
Path: Get-Alias ? → Get-Alias % → Get-Alias sort → Get-Process | ? { $_.CPU -gt 10 }

### Q6
Answer: Get-Content cmdlet using the -Tail parameter.
Path: Get-Command *content* → Get-Help Get-Content -Parameter * → Get-Content C:\Windows\System32\drivers\etc\hosts -Tail 2

### Q7
Answer: about_Comparison_Operators, using -ceq.
Path: Get-Help about_* → Get-Help about_Comparison_Operators → 'a' -ceq 'A'

### Q8
Answer: WorkingSet property.
Path: Get-Process | Get-Member → Get-Process | Select-Object Name, WorkingSet -First 5

### Q9
Answer: Get-Process | Sort-Object CPU -Descending | Select-Object -First 5 -Property Name, CPU
Path: Get-Help Sort-Object -Examples → Get-Help Select-Object -Examples → Get-Process | Sort-Object CPU -Descending | Select-Object -First 5 -Property Name, CPU

### Q10
Answer: Test-NetConnection cmdlet with the -Port parameter.
Path: Get-Command *port* → Get-Command *Connection* → Get-Help Test-NetConnection -Parameter * → Test-NetConnection -ComputerName localhost -Port 80

### Q11
Answer: Import-Csv cmdlet with the -Delimiter parameter.
Path: Get-Command *csv* → Get-Help Import-Csv -Examples → Get-Help Import-Csv -Parameter Delimiter

### Q12
Answer: Current execution policies on my system from Get-ExecutionPolicy -List: MachinePolicy=Undefined, UserPolicy=Undefined, Process=Undefined, CurrentUser=Undefined, LocalMachine=RemoteSigned. Policy scopes are explained in about_Scopes.
Path: Get-ExecutionPolicy -List → Get-Help about_* → Get-Help about_Scopes

### Q13
Answer: Get-WinEvent cmdlet using the -MaxEvents parameter.
Path: Get-Command *event* → Get-Help Get-EventLog -Parameter * (unavailable in PowerShell 7) → Get-Help Get-WinEvent -Parameter * → Get-WinEvent -LogName System -MaxEvents 20

### Q14
Answer: System.DateTime object, using the AddDays() method.
Path: Get-Date | Get-Member → (Get-Date).AddDays(90)

### Q15
Answer: The -WhatIf parameter is documented in about_CommonParameters.
Path: Get-Help Stop-Service -Parameter * → Get-Help about_CommonParameters

## Result
Locating the exact syntax in CMD required considerably more trial and error. For Q1, running sc stop /? immediately triggered syntax error 123, and sc /? only displayed a raw list of flags without clarifying how dependent services are handled. For Q7, if /? covered basic comparisons and /I for case-insensitivity, yet lacked a case-sensitive operator like -ceq, pattern matching such as -like and -match, and conceptual help articles. For Q13, wevtutil /? pointed to qe for querying event logs, forcing me to inspect wevtutil qe /? separately to discover how to filter and cap results, all without usage examples.
Overall, CMD proved harder to navigate because its built-in help is brief and consists mostly of switch lists lacking examples or conceptual context. I hit the biggest roadblocks on Q1 in CMD when sc stop /? threw an error, and on Q13 where Get-EventLog was absent in PowerShell 7 while CMD required chaining wevtutil /? and wevtutil qe /?. PowerShell required more initial commands to narrow down the right cmdlet, but combining Get-Command, Get-Help -Parameter, Get-Member, and about_* topics made pinpointing the exact solution much more reliable once I knew where to look.

## What did not work the first time
* For Q1, I initially ran Get-Command *Service* -Parameter * by mistake and got an error because -Parameter belongs to Get-Help, not Get-Command.
* For Q13, I tried Get-EventLog first, which is not available in PowerShell 7, so I searched with Get-Command *event* instead and switched to Get-WinEvent.

## Evidence
* evidence/cmd-equivalents.txt — raw CMD help outputs saved for Q1, Q7, and Q13.

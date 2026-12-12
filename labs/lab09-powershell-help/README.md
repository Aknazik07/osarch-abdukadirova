# Lab 9 — The help-system scavenger hunt

## Environment
- Shell: PowerShell 7.7.1 (pwsh)
- Help updated locally via Update-Help -UICulture en-US -ErrorAction SilentlyContinue

## Part 1 — PowerShell Help Scavenger Hunt

### Q1
Answer: Stop-Service with the -Force parameter (forces the cmdlet to stop a service even if it has dependent services).
Path: Get-Command *service* → Get-Help Stop-Service -Examples → Get-Help Stop-Service -Parameter Force

### Q2
Answer: Get-Command -Noun Process
Path: Get-Command -Noun Process

### Q3
Answer: -Recurse (gets items in the specified locations and all child items) and -Depth (controls the number of subdirectory levels included in recursion).
Path: Get-Help Get-ChildItem -Examples → Get-Help Get-ChildItem -Parameter Recurse,Depth

### Q4
Answer: Get-ChildItem -Hidden or Get-ChildItem -Attributes Hidden (by default Get-ChildItem omits hidden items; -Hidden or -Attributes Hidden returns only hidden items).
Path: Get-Help Get-ChildItem -Parameter Attributes → Get-Help Get-ChildItem -Parameter Hidden

### Q5
Answer: ? → Where-Object, % → ForEach-Object, sort → Sort-Object.
Path: Get-Alias ?,%,sort
### Q6
Answer: Get-Content with the -Tail parameter (or its alias -Last), e.g. Get-Content <file> -Tail 10 (specifies the number of lines from the end of a file).
Path: Get-Help Get-Content -Parameter Tail

### Q7
Answer: about_Comparison_Operators, and -ceq for case-sensitive equality.
Path: Get-Help about_*comparison*
### Q8
Answer: Memory usage properties on process objects include WorkingSet (alias WS, also WorkingSet64 / PM depending on view), found via Get-Process | Get-Member -MemberType Property.
Path: Get-Process | Get-Member -MemberType Property

### Q9
Answer: Get-Process | Sort-Object CPU -Descending | Select-Object -First 5 Name,CPU
Path: Get-Help Sort-Object -Parameter Property,Descending → Get-Help Select-Object -Parameter First,Property → Get-Process | Sort-Object CPU -Descending | Select-Object -First 5 Name,CPU

### Q10
Answer: Test-NetConnection with the -Port parameter (tests TCP connectivity to a specified port on a remote host).
Path: Get-Command *connection* → Get-Help Test-NetConnection -Parameter Port
### Q11
Answer: Remove-Module removes modules from the current session (e.g., Remove-Module -Name "<ModuleName>" or Get-Module | Remove-Module).
Path: Get-Command *module* → Get-Help Remove-Module -Examples

### Q12
Answer: about_Environment_Variables (and about_Environment_Provider); environment variables are accessed and managed via $env:<Name> or the Env: drive (e.g., $Env:windir, Get-ChildItem Env:).
Path: Get-Help about_*environment* → Get-Help about_Environment_Variables
### Q13
Answer: Where-Object with a property comparison (e.g., Get-ChildItem | Where-Object Length -gt 1000).
Path: Get-Help Where-Object -Parameter Property → Get-ChildItem | Where-Object Length -gt 1000

### Q14
Answer: Select-Object -ExpandProperty <PropertyName> extracts and outputs the values of the specified property directly rather than returning objects with named properties.
Path: Get-Help Select-Object -Parameter ExpandProperty

### Q15
Answer: about_Pipelines (along with related topics such as about_Pipeline_Chain_Operators), found via Get-Help about_*pipeline*.
Path: Get-Help about_*pipeline*
## Part 2 — CMD Equivalents & Shell Comparison

### CMD 1 — Listing directory contents (dir)
Answer: dir (with switches such as /s for subdirectories and /a:h for hidden files; PowerShell equivalent: Get-ChildItem).
Path: cmd /c "help dir" | Out-File "labs\lab09-powershell-help\evidence\cmd-equivalents.txt" -Append

### CMD 2 — Searching files (where)
Answer: where (searches for files matching a pattern/path in PATH or specified directories; PowerShell equivalent: Get-ChildItem / Where-Object).
Path: cmd /c "where /?" | Out-File "labs\lab09-powershell-help\evidence\cmd-equivalents.txt" -Append

### CMD 3 — Environment variables (set)
Answer: set (displays, sets, or removes environment variables in CMD, alongside dynamic variables like %CD%, %DATE%, %TIME%, %RANDOM%, %ERRORLEVEL%; PowerShell equivalent: $env:<NAME> and Env: provider).
Path: cmd /c "set /?" | Out-File "labs\lab09-powershell-help\evidence\cmd-equivalents.txt" -Append

## Summary — PowerShell vs. CMD
Unlike CMD—which relies on short text-based commands and compact /? help screens with one-letter switches and few or no usage examples—PowerShell works with structured .NET objects across the pipeline and provides unified discovery tools (Get-Command, Get-Help with -Examples / -Parameter / -Full, Get-Member, and about_* conceptual topics). In this lab, working with object properties, filtering (Where-Object), sorting (Sort-Object), and expanding property values (Select-Object -ExpandProperty) took more initial mental effort than classic CMD commands, because you have to think in terms of object members and pipeline flow rather than plain text output, whereas CMD's help output was often terse and less detailed when checking specific behavior or flags.

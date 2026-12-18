Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$labRoot    = Split-Path -Parent $PSScriptRoot
$inputDir   = Join-Path $labRoot 'input'
$outputDir  = Join-Path $labRoot 'output'
$staffPath  = Join-Path $inputDir 'staff.csv'
$invPath    = Join-Path $inputDir 'inventory.csv'

New-Item -ItemType Directory -Path $outputDir -Force | Out-Null

# Step 1: live data from current machine
if ($IsWindows -or ($PSVersionTable.PSVersion.Major -lt 6)) {
    $hostName   = $env:COMPUTERNAME
    $osObj      = Get-CimInstance Win32_OperatingSystem
    $osVersion  = "$($osObj.Caption) $($osObj.Version)"
    $csObj      = Get-CimInstance Win32_ComputerSystem
    $memGB      = [math]::Round($csObj.TotalPhysicalMemory / 1GB, 1)
    $diskObj    = Get-CimInstance Win32_LogicalDisk -Filter "DeviceID='C:'"
    $freeDiskGB = [math]::Round($diskObj.FreeSpace / 1GB, 1)
    $loggedUser = $csObj.UserName
} else {
    $hostName   = [Environment]::MachineName
    $osVersion  = [Environment]::OSVersion.ToString()
    $loggedUser = [Environment]::UserName
    if ($IsMacOS) {
        $memBytes = [double](sysctl -n hw.memsize)
    } else {
        $memLine  = (free -b | Select-String 'Mem:').ToString() -split '\s+'
        $memBytes = [double]$memLine[1]
    }
    $memGB      = [math]::Round($memBytes / 1GB, 1)
    $rootDrive  = Get-PSDrive -PSProvider FileSystem | Where-Object Root -eq '/' | Select-Object -First 1
    $freeDiskGB = [math]::Round($rootDrive.Free / 1GB, 1)
}
$uptimeDays = [math]::Round((Get-Uptime).TotalDays, 1)

$liveMachine = [PSCustomObject]@{
    Hostname   = $hostName
    OS         = $osVersion
    MemoryGB   = $memGB
    FreeDiskGB = $freeDiskGB
    UptimeDays = $uptimeDays
    LoggedUser = $loggedUser
}

$staffRaw = Import-Csv -Path $staffPath
$invRaw   = Import-Csv -Path $invPath
$rowsIn   = @($staffRaw).Count

$deptMap = @{
    'it'                     = 'IT'
    'i.t.'                   = 'IT'
    'information technology' = 'IT'
    'finance'                = 'Finance'
    'fin'                    = 'Finance'
    'hr'                     = 'HR'
    'human resources'        = 'HR'
    'sales'                  = 'Sales'
    'logistics'              = 'Logistics'
}
$dateFormats = [string[]]@('yyyy-MM-dd', 'dd.MM.yyyy')
$invCulture  = [System.Globalization.CultureInfo]::InvariantCulture
$dateStyle   = [System.Globalization.DateTimeStyles]::None

# Step 3: normalize, deduplicate, flag
$seenIds = @{}
$duplicatesRemoved = 0
$cleanedStaff = New-Object System.Collections.Generic.List[object]

foreach ($row in $staffRaw) {
    $empIdRaw = if ($row.PSObject.Properties['EmployeeId']) { [string]$row.EmployeeId } else { '' }
    $empId    = ($empIdRaw -replace '[\u0000-\u001F\u007F\uFEFF]', '').Trim().ToUpperInvariant()

    if ($empId -and $seenIds.ContainsKey($empId)) {
        $duplicatesRemoved++
        continue
    }
    if ($empId) { $seenIds[$empId] = $true }

    $fullName = if ($row.PSObject.Properties['FullName']) { (([string]$row.FullName) -replace '[\u0000-\u001F\u007F\uFEFF]', '').Trim() } else { '' }
    $deptRaw  = if ($row.PSObject.Properties['Department']) { (([string]$row.Department) -replace '[\u0000-\u001F\u007F\uFEFF]', '').Trim() } else { '' }
    $deptKey  = $deptRaw.ToLowerInvariant()
    $dept     = if ($deptMap.ContainsKey($deptKey)) { $deptMap[$deptKey] } else { $deptRaw }
    $email    = if ($row.PSObject.Properties['Email']) { (([string]$row.Email) -replace '[\u0000-\u001F\u007F\uFEFF]', '').Trim().ToLowerInvariant() } else { '' }
    $hostVal  = if ($row.PSObject.Properties['Hostname']) { (([string]$row.Hostname) -replace '[\u0000-\u001F\u007F\uFEFF]', '').Trim() } else { '' }
    $hireRaw  = if ($row.PSObject.Properties['HireDate']) { (([string]$row.HireDate) -replace '[\u0000-\u001F\u007F\uFEFF]', '').Trim() } else { '' }

    $parsedDate = [datetime]::MinValue
    $dateOk = [datetime]::TryParseExact(
        $hireRaw,
        $dateFormats,
        $invCulture,
        $dateStyle,
        [ref]$parsedDate
    )
    $hireDateOut = if ($dateOk) { $parsedDate.ToString('yyyy-MM-dd') } else { $hireRaw }

    $issues = New-Object System.Collections.Generic.List[string]
    if (-not $empId)    { $issues.Add('missing EmployeeId') }
    if (-not $fullName) { $issues.Add('missing FullName') }
    if (-not $deptKey)  { $issues.Add('missing Department') } elseif (-not $deptMap.ContainsKey($deptKey)) { $issues.Add("unknown department: $deptRaw") }
    if (-not $hireRaw)  { $issues.Add('missing HireDate') } elseif (-not $dateOk) { $issues.Add("bad date: $hireRaw") }
    if (-not $hostVal)  { $issues.Add('missing Hostname') }

    $cleanedStaff.Add([PSCustomObject]@{
        EmployeeId = $empId
        FullName   = $fullName
        Department = if ($dept) { $dept } else { 'Unassigned' }
        Email      = $email
        Hostname   = $hostVal
        HireDate   = $hireDateOut
        Issues     = $issues
    })
}

# Step 4: machines table + live machine
$machinesByHost = @{}
$usedHosts      = @{}

foreach ($m in @($invRaw) + @($liveMachine)) {
    $h = (([string]$m.Hostname) -replace '[\u0000-\u001F\u007F\uFEFF]', '').Trim()
    if (-not $h) { continue }
    $hKey = $h.ToLowerInvariant()
    if (-not $machinesByHost.ContainsKey($hKey)) {
        $machinesByHost[$hKey] = [PSCustomObject]@{
            Hostname   = $h
            OS         = if ($m.PSObject.Properties['OS']) { [string]$m.OS } else { '' }
            MemoryGB   = if ($m.PSObject.Properties['MemoryGB']) { [string]$m.MemoryGB } else { '' }
            FreeDiskGB = if ($m.PSObject.Properties['FreeDiskGB']) { [string]$m.FreeDiskGB } else { '' }
            UptimeDays = if ($m.PSObject.Properties['UptimeDays']) { [string]$m.UptimeDays } else { '' }
        }
    }
}

$fleetRows = New-Object System.Collections.Generic.List[object]
$flaggedCount = 0
$okCount = 0

foreach ($p in $cleanedStaff) {
    $issues = New-Object System.Collections.Generic.List[string]
    foreach ($i in $p.Issues) { $issues.Add($i) }

    $machine = $null
    if ($p.Hostname) {
        $hKey = $p.Hostname.ToLowerInvariant()
        if ($machinesByHost.ContainsKey($hKey)) {
            $machine = $machinesByHost[$hKey]
            $usedHosts[$hKey] = $true
        } else {
            $issues.Add('no machine report')
        }
    }

    $status = if ($issues.Count -gt 0) { 'FLAGGED'; $flaggedCount++ } else { 'OK'; $okCount++ }

    $fleetRows.Add([PSCustomObject]@{
        EmployeeId = $p.EmployeeId
        FullName   = $p.FullName
        Department = $p.Department
        Email      = $p.Email
        Hostname   = $p.Hostname
        HireDate   = $p.HireDate
        OS         = if ($machine) { $machine.OS } else { '' }
        MemoryGB   = if ($machine) { $machine.MemoryGB } else { '' }
        FreeDiskGB = if ($machine) { $machine.FreeDiskGB } else { '' }
        UptimeDays = if ($machine) { $machine.UptimeDays } else { '' }
        Status     = $status
        Issue      = ($issues -join '; ')
    })
}

$unownedMachines = foreach ($kv in $machinesByHost.GetEnumerator()) {
    if (-not $usedHosts.ContainsKey($kv.Key)) { $kv.Value }
}

$needsAttention = $machinesByHost.Values | Where-Object {
    $tmpFree = 0.0; $tmpUp = 0.0
    $freeOk = ([double]::TryParse($_.FreeDiskGB, [System.Globalization.NumberStyles]::Any, $invCulture, [ref]$tmpFree) -and ($tmpFree -lt 10))
    $upOk   = ([double]::TryParse($_.UptimeDays, [System.Globalization.NumberStyles]::Any, $invCulture, [ref]$tmpUp) -and ($tmpUp -gt 30))
    $freeOk -or $upOk
}

# Step 5: export CSV & HTML
$csvOut = Join-Path $outputDir 'fleet-clean.csv'
$fleetRows | Export-Csv -Path $csvOut -Encoding utf8BOM

$summaryObj = [PSCustomObject]@{
    RowsIn            = $rowsIn
    DuplicatesRemoved = $duplicatesRemoved
    RowsFlagged       = $flaggedCount
    RowsOK            = $okCount
    SumCheck          = "$rowsIn = $okCount + $flaggedCount + $duplicatesRemoved"
}
$summaryHtml = $summaryObj | ConvertTo-Html -Fragment -As List

$deptSections = foreach ($grp in ($fleetRows | Group-Object Department | Sort-Object Name)) {
    $sorted = $grp.Group | Sort-Object FullName
    $tbl    = $sorted | Select-Object EmployeeId, FullName, Email, Hostname, HireDate, Status, Issue | ConvertTo-Html -Fragment
    "<h2>$($grp.Name) ($($grp.Count))</h2>`n$tbl"
}

$attentionHtml = if (@($needsAttention).Count -gt 0) {
    $needsAttention | Select-Object Hostname, OS, MemoryGB, FreeDiskGB, UptimeDays | ConvertTo-Html -Fragment
} else { '<p>None</p>' }

$unownedHtml = if (@($unownedMachines).Count -gt 0) {
    $unownedMachines | Select-Object Hostname, OS, MemoryGB, FreeDiskGB, UptimeDays | ConvertTo-Html -Fragment
} else { '<p>None</p>' }

$flaggedRows = $fleetRows | Where-Object Status -eq 'FLAGGED'
$flaggedHtml = if (@($flaggedRows).Count -gt 0) {
    $flaggedRows | Select-Object EmployeeId, FullName, Department, Hostname, Issue | ConvertTo-Html -Fragment
} else { '<p>None</p>' }

$bodyHtml = @"
<h1>Fleet Report</h1>
<h2>Summary</h2>
$summaryHtml
$($deptSections -join "`n")
<h2>Needs attention</h2>
$attentionHtml
<h2>Machines with no owner</h2>
$unownedHtml
<h2>Flagged rows</h2>
$flaggedHtml
"@

$htmlOut = Join-Path $outputDir 'fleet-report.html'
ConvertTo-Html -Title 'Fleet Report' -Body $bodyHtml | Out-File -FilePath $htmlOut -Encoding utf8BOM

Write-Output "Done. In=$rowsIn OK=$okCount Flagged=$flaggedCount Dupes=$duplicatesRemoved"


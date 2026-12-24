<#
.SYNOPSIS
    Cleans the HR staff export and builds a report by department.
.DESCRIPTION
    Removes duplicates by Email (case-insensitive, trimmed), normalises Department names
    and dates (yyyy-MM-dd), flags records with missing required fields, unknown departments,
    or invalid dates/salaries instead of silently dropping them, exports staff-clean.csv and
    staff-report.html, and prints a summary.
.PARAMETER InputPath
    Path to the source CSV.
.PARAMETER OutputDir
    Directory for staff-clean.csv and staff-report.html.
.EXAMPLE
    .\Build-StaffReport.ps1 -InputPath .\input\staff-raw.csv -OutputDir .\output
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$InputPath,

    [Parameter(Mandatory = $true)]
    [string]$OutputDir
)

if (-not (Test-Path -LiteralPath $InputPath -PathType Leaf)) {
    [Console]::Error.WriteLine("ERROR: Input file not found: $InputPath")
    exit 1
}

$DepartmentMap = @{
    "fin"                    = "Finance"
    "finance"                = "Finance"
    "hr"                     = "Human Resources"
    "human resources"        = "Human Resources"
    "it"                     = "Information Technology"
    "information technology" = "Information Technology"
    "ops"                    = "Operations"
    "operations"             = "Operations"
    "sales"                  = "Sales"
}

function Resolve-Department {
    param([string]$Dept)
    if ([string]::IsNullOrWhiteSpace($Dept)) {
        return [pscustomobject]@{ Value = "Unknown"; Known = $false }
    }
    $clean = (($Dept.Trim() -replace '\.', '') -replace '\s+', ' ').ToLowerInvariant()
    if ($DepartmentMap.ContainsKey($clean)) {
        return [pscustomobject]@{ Value = $DepartmentMap[$clean]; Known = $true }
    }
    return [pscustomobject]@{ Value = $Dept.Trim(); Known = $false }
}

function Normalize-Name {
    param([string]$Name)
    if ([string]::IsNullOrWhiteSpace($Name)) { return "" }
    $trimmed = ($Name.Trim() -replace '\s+', ' ')
    $ti = (Get-Culture).TextInfo
    return $ti.ToTitleCase($trimmed.ToLowerInvariant())
}

function Normalize-Date {
    param([string]$DateStr)
    if ([string]::IsNullOrWhiteSpace($DateStr)) { return $null }
    [string[]]$formats = @(
        'yyyy-MM-dd',
        'dd.MM.yyyy',
        'd.M.yyyy',
        'M/d/yyyy',
        'MM/dd/yyyy'
    )
    $culture = [System.Globalization.CultureInfo]::InvariantCulture
    $parsed = [datetime]::MinValue
    if ([datetime]::TryParseExact($DateStr.Trim(), $formats, $culture, [System.Globalization.DateTimeStyles]::None, [ref]$parsed)) {
        return $parsed.ToString('yyyy-MM-dd')
    }
    return $null
}

function Try-ParseSalary {
    param([string]$Raw)
    if ([string]::IsNullOrWhiteSpace($Raw)) { return $null }
    $cleaned = ($Raw.Trim() -replace '[^\d\.,-]', '')
    if ($cleaned -notmatch '^-?\d+([.,]\d+)?$') { return $null }
    $normalized = $cleaned -replace ',', '.'
    $val = 0.0
    if ([double]::TryParse($normalized, [System.Globalization.NumberStyles]::Float, [System.Globalization.CultureInfo]::InvariantCulture, [ref]$val)) {
        return [math]::Round($val, 2)
    }
    return $null
}

$importParams = @{ LiteralPath = $InputPath }
if ($PSVersionTable.PSVersion.Major -ge 7) {
    $importParams['Encoding'] = 'UTF8'
}
$rawRows = Import-Csv @importParams
$rowsIn = @($rawRows).Count

$seenEmails = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
$seenFallbackKeys = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
$duplicatesRemoved = 0
$flaggedRows = New-Object System.Collections.Generic.List[object]
$cleanRows = New-Object System.Collections.Generic.List[object]

foreach ($row in $rawRows) {
    $emailRaw = if ($row.Email) { $row.Email.Trim() } else { "" }
    $emailKey = $emailRaw.ToLowerInvariant()
    $empId = if ($row.EmployeeID) { $row.EmployeeID.Trim() } else { "" }
    $fullName = Normalize-Name -Name $row.FullName
    $deptRaw = if ($row.Department) { $row.Department.Trim() } else { "" }
    $hireDateRaw = if ($row.HireDate) { $row.HireDate.Trim() } else { "" }
    $salaryRaw = if ($row.Salary) { $row.Salary.Trim() } else { "" }
    $pos = if ($row.Position) { ($row.Position.Trim() -replace '\s+', ' ') } else { "" }

    $isDup = $false
    if (-not [string]::IsNullOrWhiteSpace($emailKey)) {
        if (-not $seenEmails.Add($emailKey)) { $isDup = $true }
    } elseif (-not [string]::IsNullOrWhiteSpace($empId)) {
        $fallbackKey = "id:$empId|name:$($fullName.ToLowerInvariant())"
        if (-not $seenFallbackKeys.Add($fallbackKey)) { $isDup = $true }
    }

    if ($isDup) {
        $duplicatesRemoved++
        continue
    }

    $deptInfo = Resolve-Department -Dept $deptRaw
    $dept = $deptInfo.Value
    $hireDateNorm = Normalize-Date -DateStr $hireDateRaw
    $salaryVal = Try-ParseSalary -Raw $salaryRaw

    $reasons = New-Object System.Collections.Generic.List[string]
    if ([string]::IsNullOrWhiteSpace($empId))       { $reasons.Add("Missing EmployeeID") }
    if ([string]::IsNullOrWhiteSpace($emailKey))    { $reasons.Add("Missing Email") }
    if ([string]::IsNullOrWhiteSpace($fullName))    { $reasons.Add("Missing FullName") }
    if (-not $deptInfo.Known)                       { $reasons.Add("Unknown Department: '$deptRaw'") }
    if ($null -eq $hireDateNorm)                    { $reasons.Add("Invalid HireDate: '$hireDateRaw'") }
    if ($null -eq $salaryVal -or $salaryVal -le 0)  { $reasons.Add("Invalid Salary: '$salaryRaw'") }

    $status = if ($reasons.Count -gt 0) { "FLAGGED" } else { "OK" }
    $issuesText = $reasons -join "; "

    if ($status -eq "FLAGGED") {
        $flaggedRows.Add([pscustomobject]@{
            EmployeeID = $empId
            FullName   = $fullName
            Email      = $emailKey
            Department = $dept
            HireDate   = $hireDateRaw
            Issues     = $issuesText
        })
    }

    $cleanRows.Add([pscustomobject]@{
        EmployeeID = $empId
        FullName   = $fullName
        Email      = $emailKey
        Department = $dept
        Position   = $pos
        HireDate   = if ($hireDateNorm) { $hireDateNorm } else { $hireDateRaw }
        Salary     = if ($null -ne $salaryVal) { $salaryVal } else { $salaryRaw }
        Status     = $status
        Issues     = $issuesText
    })
}

$flaggedCount = (@($cleanRows | Where-Object { $_.Status -eq "FLAGGED" })).Count

New-Item -ItemType Directory -Path $OutputDir -Force | Out-Null
$cleanCsvPath = Join-Path $OutputDir "staff-clean.csv"
$reportHtmlPath = Join-Path $OutputDir "staff-report.html"

$cleanRows | Export-Csv -LiteralPath $cleanCsvPath -NoTypeInformation -Encoding UTF8

$deptSummary = $cleanRows |
    Group-Object -Property Department |
    ForEach-Object {
        $salaries = @($_.Group | Where-Object { $_.Salary -is [double] -or $_.Salary -is [decimal] } | ForEach-Object { [double]$_.Salary })
        $totalSalary = if ($salaries.Count -gt 0) { ($salaries | Measure-Object -Sum).Sum } else { 0 }
        [pscustomobject]@{
            Department  = $_.Name
            Headcount   = $_.Count
            FlaggedRows = (@($_.Group | Where-Object { $_.Status -eq "FLAGGED" })).Count
            TotalSalary = [math]::Round($totalSalary, 2)
        }
    } | Sort-Object -Property Department

$grandTotalHeadcount = $cleanRows.Count
$grandTotalSalary = [math]::Round((($deptSummary | Measure-Object -Property TotalSalary -Sum).Sum), 2)

$deptRowsHtml = ($deptSummary | ForEach-Object {
    "<tr><td>$([System.Net.WebUtility]::HtmlEncode($_.Department))</td><td>$($_.Headcount)</td><td>$($_.FlaggedRows)</td><td>$($_.TotalSalary)</td></tr>"
}) -join "`n"

$flaggedRowsHtml = if ($flaggedRows.Count -gt 0) {
    ($flaggedRows | ForEach-Object {
        "<tr><td>$([System.Net.WebUtility]::HtmlEncode($_.EmployeeID))</td><td>$([System.Net.WebUtility]::HtmlEncode($_.FullName))</td><td>$([System.Net.WebUtility]::HtmlEncode($_.Email))</td><td>$([System.Net.WebUtility]::HtmlEncode($_.Department))</td><td>$([System.Net.WebUtility]::HtmlEncode($_.Issues))</td></tr>"
    }) -join "`n"
} else {
    "<tr><td colspan='5'>None</td></tr>"
}

$html = @"
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="utf-8" />
  <title>HR Staff Report</title>
  <style>
    body { font-family: Arial, sans-serif; margin: 24px; color: #222; }
    table { border-collapse: collapse; width: 100%; margin-bottom: 24px; }
    th, td { border: 1px solid #ccc; padding: 8px; text-align: left; }
    th { background: #f4f4f4; }
    .totals { font-weight: bold; background: #fafafa; }
  </style>
</head>
<body>
  <h1>HR Staff Report by Department</h1>
  <p>Rows in: $rowsIn | Duplicates removed: $duplicatesRemoved | Flagged (unrepairable/invalid): $flaggedCount</p>
  <table>
    <thead>
      <tr><th>Department</th><th>Headcount</th><th>Flagged Rows</th><th>Total Salary</th></tr>
    </thead>
    <tbody>
      $deptRowsHtml
      <tr class="totals"><td>Total</td><td>$grandTotalHeadcount</td><td>$flaggedCount</td><td>$grandTotalSalary</td></tr>
    </tbody>
  </table>
  <h2>Flagged Records</h2>
  <table>
    <thead>
      <tr><th>EmployeeID</th><th>FullName</th><th>Email</th><th>Department</th><th>Issues</th></tr>
    </thead>
    <tbody>
      $flaggedRowsHtml
    </tbody>
  </table>
</body>
</html>
"@

Set-Content -LiteralPath $reportHtmlPath -Value $html -Encoding UTF8

Write-Output "Summary: rows_in=$rowsIn, duplicates_removed=$duplicatesRemoved, flagged_unrepairable=$flaggedCount, clean_exported=$($cleanRows.Count)"
exit 0

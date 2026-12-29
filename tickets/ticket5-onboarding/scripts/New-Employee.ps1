<#
.SYNOPSIS
Creates a disabled local Windows user account for onboarding and logs the action.
.DESCRIPTION
Refuses to run if the account already exists. Optionally adds the user to a local group.
Compatible with Windows PowerShell 5.1 and PowerShell 7.x.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$Username,

    [Parameter(Mandatory = $true)]
    [string]$FullName,

    [string]$GroupName = "",

    [string]$LogPath = "$env:ProgramData\EmployeeLifecycle\employee-lifecycle.log"
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

if (-not (Get-Command -Name Get-LocalUser -ErrorAction SilentlyContinue)) {
    Write-Error "Refused: LocalAccounts cmdlets are unavailable on this OS. Run on Windows."
    exit 1
}

$existing = Get-LocalUser -Name $Username -ErrorAction SilentlyContinue
if ($null -ne $existing) {
    Write-Error "Refused: local user '$Username' already exists. No changes made."
    exit 1
}

$tempPassword = ConvertTo-SecureString (New-Guid).Guid -AsPlainText -Force
$newUserParams = @{
    Name                = $Username
    FullName            = $FullName
    Password            = $tempPassword
    AccountNeverExpires = $true
}

$newLocalUserCmd = Get-Command -Name New-LocalUser -ErrorAction SilentlyContinue
if ($newLocalUserCmd -and $newLocalUserCmd.Parameters.ContainsKey("PasswordChangeNotRequired")) {
    $newUserParams["PasswordChangeNotRequired"] = $true
}

New-LocalUser @newUserParams | Out-Null
Disable-LocalUser -Name $Username

if (-not [string]::IsNullOrWhiteSpace($GroupName)) {
    $group = Get-LocalGroup -Name $GroupName -ErrorAction SilentlyContinue
    if ($null -eq $group) {
        New-LocalGroup -Name $GroupName | Out-Null
    }
    Add-LocalGroupMember -Group $GroupName -Member $Username
}

$logDir = Split-Path -Path $LogPath -Parent
if (-not [string]::IsNullOrWhiteSpace($logDir) -and -not (Test-Path -Path $logDir)) {
    New-Item -ItemType Directory -Path $logDir -Force | Out-Null
}

$timestamp = (Get-Date).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ssZ")
$groupLabel = if ([string]::IsNullOrWhiteSpace($GroupName)) { "none" } else { $GroupName }
$entry = "$timestamp ACTION=ONBOARD OS=windows USER=$Username GROUP=$groupLabel ACCOUNT_DISABLED_UNTIL_PROVISION=true"
Add-Content -Path $LogPath -Value $entry

Write-Output "Created disabled account '$Username' (group: $groupLabel) and logged action."

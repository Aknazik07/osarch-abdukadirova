<#
.SYNOPSIS
Disables a local Windows user account for offboarding, removes group memberships, and logs the action.
.DESCRIPTION
Refuses to run if the account does not exist or if not running as Administrator. Preserves the user profile folder.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$Username,

    [string]$LogPath = "$env:ProgramData\EmployeeLifecycle\employee-lifecycle.log"
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$principal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Error "Refused: run PowerShell as Administrator. No changes made."
    exit 1
}

if (-not (Get-Command -Name Get-LocalUser -ErrorAction SilentlyContinue)) {
    Write-Error "Refused: LocalAccounts cmdlets are unavailable on this OS. Run on Windows."
    exit 1
}

$existing = Get-LocalUser -Name $Username -ErrorAction SilentlyContinue
if ($null -eq $existing) {
    Write-Error "Refused: local user '$Username' does not exist. No changes made."
    exit 1
}

Disable-LocalUser -Name $Username

$removedGroups = 0
$groups = Get-LocalGroup -ErrorAction SilentlyContinue
foreach ($g in $groups) {
    if ($g.Name -eq "Users") { continue }
    $members = Get-LocalGroupMember -Group $g.Name -ErrorAction SilentlyContinue
    if ($members | Where-Object { $_.Name -like "*\$Username" -or $_.Name -eq $Username }) {
        try {
            Remove-LocalGroupMember -Group $g.Name -Member $Username -ErrorAction Stop
            $removedGroups++
        }
        catch {
            Write-Warning "Could not remove '$Username' from group '$($g.Name)': $($_.Exception.Message)"
        }
    }
}

$profilePath = Join-Path -Path "$env:SystemDrive\Users" -ChildPath $Username
$profilePreserved = Test-Path -Path $profilePath

$logDir = Split-Path -Path $LogPath -Parent
if (-not [string]::IsNullOrWhiteSpace($logDir) -and -not (Test-Path -Path $logDir)) {
    New-Item -ItemType Directory -Path $logDir -Force | Out-Null
}

$timestamp = (Get-Date).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ssZ")
$entry = "$timestamp ACTION=OFFBOARD OS=windows USER=$Username REMOVED_GROUPS=$removedGroups PROFILE_PRESERVED=$profilePreserved"
Add-Content -Path $LogPath -Value $entry

Write-Output "Disabled '$Username', removed from $removedGroups group(s), preserved profile ($profilePreserved), and logged action."

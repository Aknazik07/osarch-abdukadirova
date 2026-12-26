<#
.SYNOPSIS
  Admin helper for disk, users, account checks, and onboarding.
.DESCRIPTION
  Shows disk drives, active sessions, account details, or onboards a local user.
.EXAMPLE
  .\scripts\tool.ps1 -Action Disk
.EXAMPLE
  .\scripts\tool.ps1 -Action Check -UserName dabenova
#>
[CmdletBinding()]
param(
    [ValidateSet('Disk', 'Users', 'Check', 'NewUser')]
    [string]$Action,

    [string]$UserName
)

Import-Module Microsoft.PowerShell.LocalAccounts -UseWindowsPowerShell -ErrorAction SilentlyContinue

function Fail-Line([string]$Message, [int]$Code) {
    [Console]::Error.WriteLine($Message)
    exit $Code
}

function Test-IsAdmin {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($identity)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Assert-ValidUserName([string]$Name) {
    if ([string]::IsNullOrWhiteSpace($Name)) {
        Fail-Line "tool.ps1: give a user name, for example: tool.ps1 -Action Check -UserName dabenova" 2
    }
    if ($Name -cmatch '^[a-z][a-z0-9]{2,15}$') {
        return
    }
    Fail-Line "tool.ps1: user name must be 3-16 lowercase letters or digits, got '$Name'" 2
}

function Show-Menu {
    Write-Host "1) Disk"
    Write-Host "2) Users"
    Write-Host "3) Check"
    Write-Host "4) NewUser"
}

if (-not $PSBoundParameters.ContainsKey('Action') -or [string]::IsNullOrWhiteSpace($Action)) {
    Show-Menu
    $choice = (Read-Host "Select 1-4").Trim()
    switch ($choice) {
        '1' { $Action = 'Disk' }
        '2' { $Action = 'Users' }
        '3' { $Action = 'Check' }
        '4' { $Action = 'NewUser' }
        default { Fail-Line "tool.ps1: '$choice' is not an entry. Use Disk, Users, Check or NewUser." 2 }
    }
}

switch ($Action) {
    'Disk' {
        Get-PSDrive -PSProvider FileSystem
    }
    'Users' {
        quser
    }
    'Check' {
        if ([string]::IsNullOrWhiteSpace($UserName)) {
            $UserName = (Read-Host "UserName").Trim()
        }
        Assert-ValidUserName $UserName
        net user $UserName
    }
    'NewUser' {
        if ([string]::IsNullOrWhiteSpace($UserName)) {
            $UserName = (Read-Host "UserName").Trim()
        }
        Assert-ValidUserName $UserName
        if (-not (Test-IsAdmin)) {
            Fail-Line "tool.ps1: run PowerShell as Administrator to onboard '$UserName'" 2
        }
        if (Get-LocalUser -Name $UserName -ErrorAction SilentlyContinue) {
            Fail-Line "tool.ps1: account '$UserName' already exists - nothing changed" 3
        }
        if (-not (Get-LocalGroup -Name 'staff' -ErrorAction SilentlyContinue)) {
            New-LocalGroup -Name 'staff' | Out-Null
        }
        $password = Read-Host -AsSecureString "Password"
        New-LocalUser -Name $UserName -Password $password | Out-Null
        Add-LocalGroupMember -Group 'Users' -Member $UserName
        Add-LocalGroupMember -Group 'staff' -Member $UserName
        net user $UserName /logonpasswordchg:yes
    }
}

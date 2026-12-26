[CmdletBinding()]
param([string]$InputPath = (Join-Path $PSScriptRoot '../examples/demo.json'))
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot '../modules/OpsReporting.psm1') -Force
$data = Get-Content -LiteralPath $InputPath -Raw | ConvertFrom-Json
$disks = @($data.disks | ForEach-Object {
    Get-DiskAssessment -Drive $_.drive -SizeBytes $_.sizeBytes -FreeBytes $_.freeBytes
})
$accounts = @($data.accounts | ForEach-Object {
    $last = if ($null -ne $_.lastLogon) { [datetime]$_.lastLogon } else { $null }
    Get-AccountAssessment -Account $_.account -Enabled $_.enabled -LastLogon $last -Created ([datetime]$_.created) -PasswordNeverExpires $_.passwordNeverExpires -Now ([datetime]$data.now)
})
[pscustomobject]@{ Disks = $disks; Accounts = $accounts } | ConvertTo-Json -Depth 5

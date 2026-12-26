[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Server,
    [Parameter(Mandatory)][string]$SearchBase,
    [ValidateRange(1,3650)][int]$InactiveDays = 90,
    [pscredential]$Credential,
    [string]$OutputRoot = (Join-Path $PSScriptRoot '../reports/ad')
)
$ErrorActionPreference = 'Stop'
Import-Module ActiveDirectory -ErrorAction Stop
Import-Module (Join-Path $PSScriptRoot '../modules/OpsReporting.psm1') -Force
$argsAD = @{
    Filter = '*'; SearchBase = $SearchBase; SearchScope = 'Subtree'
    Server = $Server; Properties = @('LastLogonDate','whenCreated','PasswordNeverExpires')
    ErrorAction = 'Stop'
}
if ($Credential) { $argsAD.Credential = $Credential }
$now = Get-Date
$rows = @(Get-ADUser @argsAD | ForEach-Object {
    Get-AccountAssessment -Account $_.SamAccountName -Enabled $_.Enabled -LastLogon $_.LastLogonDate -Created $_.whenCreated -PasswordNeverExpires $_.PasswordNeverExpires -InactiveDays $InactiveDays -Now $now
})
$dir = New-RunDirectory -Root $OutputRoot
Export-SafeCsv -Rows $rows -Columns Account,Enabled,LastLogon,Created,EstimatedInactiveDays,PasswordNeverExpires,Status -Path (Join-Path $dir 'account-review.csv')
[pscustomobject]@{
    CollectedUtc = [datetime]::UtcNow.ToString('o'); AccountCount = $rows.Count
    InactiveDaysThreshold = $InactiveDays
    InactiveReview = @($rows | Where-Object Status -eq 'INACTIVE_REVIEW').Count
    NoLogonReview = @($rows | Where-Object Status -eq 'NO_LOGON_REVIEW').Count
    Disabled = @($rows | Where-Object Status -eq 'DISABLED').Count
    PasswordNeverExpiresEnabled = @($rows | Where-Object { $_.Enabled -and $_.PasswordNeverExpires }).Count
} | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $dir 'summary.json') -Encoding utf8
Write-Output $dir

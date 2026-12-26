$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot '../modules/OpsReporting.psm1') -Force
$script:passed = 0
function Assert-Equal($Actual,$Expected,$Label) {
    if ($Actual -ne $Expected) { throw "$Label : expected [$Expected], got [$Actual]" }
    $script:passed++
    Write-Host "PASS $Label"
}
Assert-Equal (Get-DiskAssessment -Drive C -SizeBytes 100 -FreeBytes 30).Status 'OK' 'Disk OK'
Assert-Equal (Get-DiskAssessment -Drive C -SizeBytes 100 -FreeBytes 20).Status 'WARNING' 'Disk warning'
Assert-Equal (Get-DiskAssessment -Drive C -SizeBytes 100 -FreeBytes 10).Status 'CRITICAL' 'Disk critical'
Assert-Equal (Get-DiskAssessment -Drive C -SizeBytes 0 -FreeBytes 0).Status 'UNKNOWN' 'Invalid capacity'
$now = [datetime]'2026-01-15T12:00:00'
$old = $now.AddDays(-365)
Assert-Equal (Get-AccountAssessment -Account a -Enabled $true -LastLogon ($now.AddDays(-90)) -Created $old -Now $now).Status 'INACTIVE_REVIEW' 'Inactive boundary'
Assert-Equal (Get-AccountAssessment -Account a -Enabled $true -Created $old -Now $now).Status 'NO_LOGON_REVIEW' 'Old no logon'
Assert-Equal (Get-AccountAssessment -Account a -Enabled $true -Created ($now.AddDays(-5)) -Now $now).Status 'NEW_NO_LOGON' 'New no logon'
Assert-Equal (Get-AccountAssessment -Account a -Enabled $false -Created $old -Now $now).Status 'DISABLED' 'Disabled'
Assert-Equal (Get-AccountAssessment -Account a -Enabled $true -LastLogon ($now.AddDays(1)) -Created $old -Now $now).Status 'UNKNOWN' 'Future timestamp'
$temp = Join-Path ([System.IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString('N'))
$dir = New-Item -ItemType Directory -Path $temp
try {
    $csv = Join-Path $temp 'test.csv'
    Export-SafeCsv -Rows @([pscustomobject]@{ Name='=1+1'; Free=12 }) -Columns Name,Free -Path $csv
    Assert-Equal (Import-Csv $csv).Name "'=1+1" 'CSV formula guard'
    Export-SafeCsv -Rows @() -Columns Name,Free -Path $csv
    Assert-Equal ((Get-Content $csv -Raw).Trim()) '"Name","Free"' 'Empty CSV headers'
    $payload = New-Item -ItemType Directory -Path (Join-Path $temp 'payload')
    $file = Join-Path $payload.FullName 'sample.txt'
    Set-Content -LiteralPath $file -Value 'demo'
    [pscustomobject]@{ ObjectCount=1; Files=@([pscustomobject]@{
        Path='sample.txt'; Size=(Get-Item $file).Length; SHA256=(Get-FileHash $file -Algorithm SHA256).Hash
    }) } | ConvertTo-Json -Depth 4 | Set-Content (Join-Path $temp 'manifest.json')
    $check = Join-Path $PSScriptRoot '../scripts/Test-BackupIntegrity.ps1'
    Assert-Equal (& $check -BackupDirectory $temp).Status 'OK' 'Valid manifest'
    Set-Content -LiteralPath $file -Value 'tampered'
    $detected = $false
    try { & $check -BackupDirectory $temp | Out-Null } catch { $detected = $true }
    Assert-Equal $detected $true 'Tampered file detected'
}
finally {
    Remove-Item -LiteralPath $temp -Recurse -Force
}
Write-Host "$script:passed assertions passed."

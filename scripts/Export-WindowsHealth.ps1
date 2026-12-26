[CmdletBinding()]
param(
    [ValidateRange(1,99)][double]$WarningPct = 20,
    [ValidateRange(1,99)][double]$CriticalPct = 10,
    [ValidateRange(1,168)][int]$EventHours = 24,
    [ValidateRange(1,10000)][int]$MaxEvents = 1000,
    [string]$OutputRoot = (Join-Path $PSScriptRoot '../reports/windows')
)
$ErrorActionPreference = 'Stop'
if ($CriticalPct -ge $WarningPct) { throw 'CriticalPct must be lower than WarningPct.' }
Import-Module (Join-Path $PSScriptRoot '../modules/OpsReporting.psm1') -Force
$dir = New-RunDirectory -Root $OutputRoot
$os = Get-CimInstance -ClassName Win32_OperatingSystem
$now = Get-Date
$system = [pscustomobject]@{
    ComputerName = $env:COMPUTERNAME; Caption = $os.Caption; Version = $os.Version
    Build = $os.BuildNumber; LastBoot = $os.LastBootUpTime
    UptimeHours = [math]::Round(($now - $os.LastBootUpTime).TotalHours,2)
    TotalMemoryGiB = [math]::Round($os.TotalVisibleMemorySize / 1MB,2)
    FreeMemoryGiB = [math]::Round($os.FreePhysicalMemory / 1MB,2)
    CollectedUtc = [datetime]::UtcNow.ToString('o')
}
$disks = @(Get-CimInstance -ClassName Win32_LogicalDisk -Filter 'DriveType=3' | ForEach-Object {
    Get-DiskAssessment -Drive $_.DeviceID -SizeBytes $_.Size -FreeBytes $_.FreeSpace -WarningPct $WarningPct -CriticalPct $CriticalPct
})
$services = @(Get-CimInstance -ClassName Win32_Service -Filter "StartMode='Auto'" | Where-Object State -ne 'Running' |
    Select-Object Name,DisplayName,State,StartMode)
$eventStatus = 'OK'
$events = @()
try {
    $events = @(Get-WinEvent -FilterHashtable @{ LogName='System'; Level=1,2,3; StartTime=$now.AddHours(-$EventHours) } -MaxEvents $MaxEvents -ErrorAction Stop |
        Select-Object TimeCreated,Id,Level,ProviderName)
}
catch {
    if ($_.FullyQualifiedErrorId -like 'NoMatchingEventsFound*') { $eventStatus = 'NO_MATCHES' }
    else { $eventStatus = 'COLLECTION_FAILED'; Write-Warning $_.Exception.Message }
}
Export-SafeCsv -Rows $disks -Columns Drive,SizeGiB,FreeGiB,FreePct,Status -Path (Join-Path $dir 'disks.csv')
Export-SafeCsv -Rows $services -Columns Name,DisplayName,State,StartMode -Path (Join-Path $dir 'services-review.csv')
Export-SafeCsv -Rows $events -Columns TimeCreated,Id,Level,ProviderName -Path (Join-Path $dir 'system-events.csv')
$system | Add-Member -NotePropertyName EventCollectionStatus -NotePropertyValue $eventStatus
$system | Add-Member -NotePropertyName EventLimitReached -NotePropertyValue ($events.Count -ge $MaxEvents)
$system | Add-Member -NotePropertyName EventHours -NotePropertyValue $EventHours
$system | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $dir 'system.json') -Encoding utf8
Write-Output $dir
if ($eventStatus -eq 'COLLECTION_FAILED') { throw 'Event collection failed; partial report saved.' }

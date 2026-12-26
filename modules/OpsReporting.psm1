Set-StrictMode -Version Latest

function Get-DiskAssessment {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Drive,
        [double]$SizeBytes,
        [double]$FreeBytes,
        [ValidateRange(1,99)][double]$WarningPct = 20,
        [ValidateRange(1,99)][double]$CriticalPct = 10
    )
    if ($CriticalPct -ge $WarningPct) { throw 'CriticalPct must be lower than WarningPct.' }
    $status = 'UNKNOWN'; $freePct = $null
    if ($SizeBytes -gt 0 -and $FreeBytes -ge 0 -and $FreeBytes -le $SizeBytes -and
        -not [double]::IsInfinity($SizeBytes) -and -not [double]::IsInfinity($FreeBytes)) {
        $raw = $FreeBytes / $SizeBytes * 100
        $freePct = [math]::Round($raw,2)
        $status = if ($raw -le $CriticalPct) { 'CRITICAL' }
                  elseif ($raw -le $WarningPct) { 'WARNING' }
                  else { 'OK' }
    }
    [pscustomobject]@{
        Drive = $Drive; SizeGiB = [math]::Round($SizeBytes / 1GB,2)
        FreeGiB = [math]::Round($FreeBytes / 1GB,2); FreePct = $freePct; Status = $status
    }
}

function Get-AccountAssessment {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Account,
        [Parameter(Mandatory)][bool]$Enabled,
        [Nullable[datetime]]$LastLogon,
        [Parameter(Mandatory)][datetime]$Created,
        [bool]$PasswordNeverExpires = $false,
        [ValidateRange(1,3650)][int]$InactiveDays = 90,
        [datetime]$Now = (Get-Date)
    )
    $age = $null
    if (-not $Enabled) { $status = 'DISABLED' }
    elseif ($null -eq $LastLogon) {
        $status = if ($Created -gt $Now) { 'UNKNOWN' }
                  elseif (($Now - $Created).TotalDays -ge $InactiveDays) { 'NO_LOGON_REVIEW' }
                  else { 'NEW_NO_LOGON' }
    }
    else {
        $age = ($Now - $LastLogon).TotalDays
        $status = if ($age -lt 0) { 'UNKNOWN' }
                  elseif ($age -ge $InactiveDays) { 'INACTIVE_REVIEW' }
                  else { 'ACTIVE' }
    }
    [pscustomobject]@{
        Account = $Account; Enabled = $Enabled
        LastLogon = if ($null -ne $LastLogon) { $LastLogon.ToString('o') } else { $null }
        Created = $Created.ToString('o')
        EstimatedInactiveDays = if ($null -ne $age) { [math]::Round($age,1) } else { $null }
        PasswordNeverExpires = $PasswordNeverExpires; Status = $status
    }
}

function New-RunDirectory {
    [CmdletBinding()]
    param([Parameter(Mandatory)][string]$Root)
    $null = [System.IO.Directory]::CreateDirectory($Root)
    $name = '{0}-{1}' -f (Get-Date -Format 'yyyyMMdd-HHmmss'),([guid]::NewGuid().ToString('N').Substring(0,8))
    New-Item -ItemType Directory -Path (Join-Path $Root $name) -ErrorAction Stop | Select-Object -ExpandProperty FullName
}
function Export-SafeCsv {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][AllowEmptyCollection()][object[]]$Rows,
        [Parameter(Mandatory)][string[]]$Columns,
        [Parameter(Mandatory)][string]$Path
    )
    if ($Rows.Count -eq 0) {
        (($Columns | ForEach-Object { '"' + $_.Replace('"','""') + '"' }) -join ',') | Set-Content -LiteralPath $Path -Encoding utf8
        return
    }
    $safe = foreach ($row in $Rows) {
        $record = [ordered]@{}
        foreach ($column in $Columns) {
            $value = $row.$column
            if ($value -is [string] -and $value -match '^\s*[=+\-@]') { $value = "'" + $value }
            $record[$column] = $value
        }
        [pscustomobject]$record
    }
    $safe | Export-Csv -LiteralPath $Path -NoTypeInformation -Encoding utf8
}
Export-ModuleMember -Function Get-DiskAssessment,Get-AccountAssessment,New-RunDirectory,Export-SafeCsv

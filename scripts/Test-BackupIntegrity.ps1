[CmdletBinding()]
param([Parameter(Mandatory)][string]$BackupDirectory)
$ErrorActionPreference = 'Stop'
$root = Get-Item -LiteralPath (Join-Path $BackupDirectory 'payload')
$manifest = Get-Content -LiteralPath (Join-Path $BackupDirectory 'manifest.json') -Raw | ConvertFrom-Json
$entries = @($manifest.Files)
if ($entries.Count -eq 0 -or $manifest.ObjectCount -lt 1) { throw 'Empty backup manifest.' }
$actual = @(Get-ChildItem -LiteralPath $root.FullName -Recurse -File -Force)
$reparse = @(Get-ChildItem -LiteralPath $root.FullName -Recurse -Force | Where-Object { $_.Attributes -band [System.IO.FileAttributes]::ReparsePoint })
if (($root.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -or $reparse.Count -gt 0) { throw 'Reparse points are not supported in backups.' }
$actualPaths = @($actual | ForEach-Object { $_.FullName.Substring($root.FullName.TrimEnd([char[]]@('\','/')).Length + 1).Replace('\','/') })
$seen = @{}
$issues = @()
foreach ($entry in $entries) {
    $rel = [string]$entry.Path
    # Manifest entries must be relative and cannot escape the payload root.
    if ([string]::IsNullOrWhiteSpace($rel) -or $rel -match '(^/|\\|:|(^|/)\.\.(/|$)|(^|/)\.(/|$)|//|/$)') {
        throw 'Invalid relative path in manifest.'
    }
    if ($seen.ContainsKey($rel)) { throw "Duplicate manifest entry: $rel" }
    $seen[$rel] = $true
    if ($rel -cnotin $actualPaths) { $issues += "Missing: $rel"; continue }
    $path = Join-Path $root.FullName $rel
    $file = Get-Item -LiteralPath $path
    if ($file.Length -ne $entry.Size -or (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash -ne $entry.SHA256) {
        $issues += "Mismatch: $rel"
    }
}
foreach ($rel in $actualPaths) { if (-not $seen.ContainsKey($rel)) { $issues += "Unexpected: $rel" } }
if ($issues.Count -gt 0) { throw ($issues -join [Environment]::NewLine) }
[pscustomobject]@{ VerifiedFiles = $entries.Count; Status = 'OK' }

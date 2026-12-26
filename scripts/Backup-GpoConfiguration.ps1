[CmdletBinding(SupportsShouldProcess, ConfirmImpact='Medium')]
param(
    [Parameter(Mandatory)][string]$Domain,
    [Parameter(Mandatory)][string]$Server,
    [string]$OutputRoot = (Join-Path $PSScriptRoot '../backups/gpo')
)
$ErrorActionPreference = 'Stop'
if (-not $PSCmdlet.ShouldProcess("$Domain via $Server", 'Create local backup of all visible group policy objects')) { return }
Import-Module GroupPolicy -ErrorAction Stop
Import-Module (Join-Path $PSScriptRoot '../modules/OpsReporting.psm1') -Force
$dir = New-RunDirectory -Root $OutputRoot
$payload = New-Item -ItemType Directory -Path (Join-Path $dir 'payload')
$objects = @(Backup-GPO -All -Domain $Domain -Server $Server -Path $payload.FullName -ErrorAction Stop)
if ($objects.Count -eq 0) { throw 'No GPO objects were returned; verify scope and permissions.' }
$files = @(Get-ChildItem -LiteralPath $payload.FullName -File -Recurse -Force)
if ($files.Count -eq 0) { throw 'Backup returned no files.' }
$base = $payload.FullName.TrimEnd([char[]]@('\','/'))
$manifest = @($files | ForEach-Object {
    [pscustomobject]@{
        Path = $_.FullName.Substring($base.Length + 1).Replace('\','/')
        Size = $_.Length
        SHA256 = (Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash
    }
})
[pscustomobject]@{
    CreatedUtc = [datetime]::UtcNow.ToString('o')
    ObjectCount = $objects.Count
    Files = $manifest
} | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath (Join-Path $dir 'manifest.json') -Encoding utf8
Write-Output $dir

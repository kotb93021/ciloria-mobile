<#
.SYNOPSIS
  Copy contract fixtures from nadara_core into nadara_mobile and verify SHA-256.

.DESCRIPTION
  Usage:
    .\scripts\sync_contract_fixtures.ps1 -CoreRepoPath "C:\Users\omar\Desktop\nadara_core"

  Copies every file under <CoreRepoPath>\tests\fixtures\contract into
  <this-repo>\test\fixtures\contract, then prints a hash table
  (file, core hash, mobile hash, MATCH/DIFF). Exits non-zero if any DIFF remains.
#>
param(
  [Parameter(Mandatory = $true)]
  [string]$CoreRepoPath
)

$ErrorActionPreference = "Stop"

$mobileRoot = Split-Path -Parent $PSScriptRoot
$coreDir = Join-Path $CoreRepoPath "tests\fixtures\contract"
$mobileDir = Join-Path $mobileRoot "test\fixtures\contract"

if (-not (Test-Path -LiteralPath $coreDir)) {
  Write-Error "Core contract fixtures not found: $coreDir"
  exit 2
}
if (-not (Test-Path -LiteralPath $mobileDir)) {
  New-Item -ItemType Directory -Path $mobileDir | Out-Null
}

$coreFiles = Get-ChildItem -LiteralPath $coreDir -File
if ($coreFiles.Count -eq 0) {
  Write-Error "No files in $coreDir"
  exit 2
}

foreach ($f in $coreFiles) {
  Copy-Item -LiteralPath $f.FullName -Destination (Join-Path $mobileDir $f.Name) -Force
}

function Get-Sha256Hex([string]$path) {
  $hash = Get-FileHash -LiteralPath $path -Algorithm SHA256
  return $hash.Hash.ToLowerInvariant()
}

Write-Host ("{0,-55} {1,-16} {2,-16} {3}" -f "file", "core", "mobile", "status")
$diffCount = 0
foreach ($f in ($coreFiles | Sort-Object Name)) {
  $coreHash = Get-Sha256Hex $f.FullName
  $mobPath = Join-Path $mobileDir $f.Name
  if (-not (Test-Path -LiteralPath $mobPath)) {
    Write-Host ("{0,-55} {1,-16} {2,-16} {3}" -f $f.Name, $coreHash.Substring(0, 12), "MISSING", "DIFF")
    $diffCount++
    continue
  }
  $mobHash = Get-Sha256Hex $mobPath
  $status = if ($coreHash -eq $mobHash) { "MATCH" } else { "DIFF"; $diffCount++ }
  Write-Host ("{0,-55} {1,-16} {2,-16} {3}" -f $f.Name, $coreHash.Substring(0, 12), $mobHash.Substring(0, 12), $status)
}

if ($diffCount -gt 0) {
  Write-Error "Fixture sync left $diffCount DIFF(s)"
  exit 1
}
Write-Host "OK: all $($coreFiles.Count) contract fixtures MATCH"
exit 0

<# 
Build script for TCP Buffer Boost (PowerShell)

This is the Windows/PowerShell equivalent of build.sh.
It creates a Magisk module ZIP with the correct structure:
  TCP_Buffer_Boost_<version>.zip

Usage:
  .\build.ps1
  .\build.ps1 -Clean
  .\build.ps1 -OutputPath .\out\TCP_Buffer_Boost_custom.zip

Notes:
  - Reads version from module/module.prop (line: version=...)
  - Zips the CONTENTS of the module/ directory (not the module/ folder itself)
  - Excludes *.git* and *.DS_Store (matching build.sh)
#>

[CmdletBinding()]
param(
  # Defaults to the folder containing this script (repo root).
  [string] $RepoRoot,

  # Remove previously built TCP_Buffer_Boost_*.zip files in the repo root
  [switch] $Clean,

  # Remove ALL *.zip files in the repo root (matches build.sh behavior; use with care)
  [switch] $CleanAllZips,

  # Optional output path for the ZIP. Defaults to <RepoRoot>\TCP_Buffer_Boost_<version>.zip
  [string] $OutputPath
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$scriptDir = $PSScriptRoot
if ([string]::IsNullOrWhiteSpace($scriptDir)) {
  $scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
}

if ([string]::IsNullOrWhiteSpace($RepoRoot)) {
  $RepoRoot = $scriptDir
}

$repoRootPath = (Resolve-Path -LiteralPath $RepoRoot).Path
$moduleDir = Join-Path $repoRootPath 'module'
$moduleProp = Join-Path $moduleDir 'module.prop'

if (-not (Test-Path -LiteralPath $moduleProp)) {
  throw "Missing file: $moduleProp"
}

$versionLine = Select-String -LiteralPath $moduleProp -Pattern '^version=' | Select-Object -First 1
if (-not $versionLine) {
  throw "Couldn't find a 'version=' line in $moduleProp"
}

$version = $versionLine.Line.Split('=', 2)[1].Trim()
if ([string]::IsNullOrWhiteSpace($version)) {
  throw "Found 'version=' but value is empty in $moduleProp"
}

$moduleName = "TCP_Buffer_Boost_$version"

Write-Host "========================================"
Write-Host "  Building: $moduleName"
Write-Host "========================================"

if ([string]::IsNullOrWhiteSpace($OutputPath)) {
  $OutputPath = Join-Path $repoRootPath "$moduleName.zip"
} else {
  # Allow relative paths
  if (-not [System.IO.Path]::IsPathRooted($OutputPath)) {
    $OutputPath = Join-Path $repoRootPath $OutputPath
  }

  $outDir = Split-Path -Parent $OutputPath
  if ($outDir -and -not (Test-Path -LiteralPath $outDir)) {
    New-Item -ItemType Directory -Path $outDir | Out-Null
  }
}

if ($CleanAllZips) {
  Get-ChildItem -LiteralPath $repoRootPath -Filter '*.zip' -File -ErrorAction SilentlyContinue | Remove-Item -Force -ErrorAction SilentlyContinue
} elseif ($Clean) {
  Get-ChildItem -LiteralPath $repoRootPath -Filter 'TCP_Buffer_Boost_*.zip' -File -ErrorAction SilentlyContinue | Remove-Item -Force -ErrorAction SilentlyContinue
}

if (Test-Path -LiteralPath $OutputPath) {
  Remove-Item -LiteralPath $OutputPath -Force
}

# Create ZIP with proper structure (root = contents of module/)
Add-Type -AssemblyName System.IO.Compression | Out-Null
Add-Type -AssemblyName System.IO.Compression.FileSystem | Out-Null

$excludedFileNamePatterns = @('*.git*', '*.DS_Store')

$files = Get-ChildItem -LiteralPath $moduleDir -Recurse -File -Force | Where-Object {
  $name = $_.Name
  foreach ($pat in $excludedFileNamePatterns) {
    if ($name -like $pat) { return $false }
  }
  return $true
}

$moduleBaseUri = New-Object System.Uri(($moduleDir.TrimEnd('\') + '\'))

$zip = [System.IO.Compression.ZipFile]::Open($OutputPath, [System.IO.Compression.ZipArchiveMode]::Create)
try {
  foreach ($file in $files) {
    $fileUri = New-Object System.Uri($file.FullName)
    $entryName = [System.Uri]::UnescapeDataString($moduleBaseUri.MakeRelativeUri($fileUri).ToString())
    [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, $file.FullName, $entryName, [System.IO.Compression.CompressionLevel]::Optimal) | Out-Null
  }
} finally {
  $zip.Dispose()
}

$zipItem = Get-Item -LiteralPath $OutputPath
$sizeBytes = $zipItem.Length
$sizeKB = [Math]::Round($sizeBytes / 1KB, 1)
$sizeMB = [Math]::Round($sizeBytes / 1MB, 2)

Write-Host ""
Write-Host "Build complete: $($zipItem.Name)"
if ($sizeMB -ge 1) {
  Write-Host "Size: ${sizeMB} MB"
} else {
  Write-Host "Size: ${sizeKB} KB"
}


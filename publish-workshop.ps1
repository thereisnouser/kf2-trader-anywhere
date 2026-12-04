[CmdletBinding()]
param(
    [string]$SdkDir,
    [switch]$Upload
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$version = '0.1.1'
$workshopId = '3845509709'
$appId = '232090'
if ($Upload) {
    throw "First publication is disabled. Use the generated update VDF for existing item $workshopId."
}

$binary = Join-Path $PSScriptRoot 'dist\BrewedPC\Script\TraderAnywhere.u'
$license = Join-Path $PSScriptRoot 'LICENSE'
foreach ($path in @($binary, $license)) {
    if (-not (Test-Path -LiteralPath $path -PathType Leaf) -or (Get-Item -LiteralPath $path).Length -eq 0) {
        throw "Required file missing or empty: $path"
    }
}

# Keep each update isolated from other SDK packages
$dist = Join-Path $PSScriptRoot 'dist'
$stage = Join-Path $dist ('workshop-update-' + $version + '-' + [guid]::NewGuid().ToString('N'))
$content = Join-Path $stage 'content'
$scriptDir = Join-Path $content 'BrewedPC\Script'
New-Item -ItemType Directory -Path $scriptDir -Force | Out-Null
$stagedBinary = Join-Path $scriptDir 'TraderAnywhere.u'
Copy-Item -LiteralPath $binary -Destination $stagedBinary
Copy-Item -LiteralPath $license -Destination (Join-Path $content 'LICENSE')

$hash = (Get-FileHash -LiteralPath $binary -Algorithm SHA256).Hash
if ($hash -ne (Get-FileHash -LiteralPath $stagedBinary -Algorithm SHA256).Hash) {
    throw 'Staged package does not match the release build.'
}

# Omit metadata fields that should remain unchanged on Steam
$vdfContentPath = $content.Replace('\', '\\')
$vdf = @(
    '"workshopitem"'
    '{'
    ('    "appid" "{0}"' -f $appId)
    ('    "publishedfileid" "{0}"' -f $workshopId)
    ('    "contentfolder" "{0}"' -f $vdfContentPath)
    ('    "changenote" "v{0}: Fix intermittent remote trader interaction loss."' -f $version)
    '}'
)
$vdfPath = Join-Path $stage 'update.vdf'
[System.IO.File]::WriteAllLines($vdfPath, [string[]]$vdf, [System.Text.UTF8Encoding]::new($false))

Write-Host "Workshop item: $workshopId"
Write-Host "Version: $version"
Write-Host "Package SHA256: $hash"
Write-Host "VDF: $vdfPath"
Write-Host "SteamCMD command: workshop_build_item `"$vdfPath`""
Write-Host 'Preparation only. Nothing was uploaded.'

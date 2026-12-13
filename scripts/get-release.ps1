<#
.SYNOPSIS
Download a Shuttlecraft release, check it, and unpack it.

.DESCRIPTION
1. Stops when the CPU lacks AVX2: releases are built for x86-64-v3 (-Force to unpack anyway).
2. Downloads Shuttlecraft-<tag>.7z and its .sha256 (default: the newest release) to a temp folder.
3. Checks the SHA-256 against the .sha256 file; stops on a mismatch.
4. When gh is on PATH, checks the GitHub build attestation (which workflow run and commit built
   the file); stops when it fails. Releases from before attestations: -SkipAttestation.
5. Unpacks with 7-Zip into <Dest>\Shuttlecraft-<tag> and points the junction <Dest>\Shuttlecraft
   at it (use-version.ps1). Older versions stay; delete them when you like.
6. Hardlinks the duplicate programs (link-duplicates.ps1), ~700 MB less on NTFS/ReFS.
Then run <Dest>\Shuttlecraft\install-setup.ps1, or pass -Setup to have it run. -WhatIf downloads and checks, unpacks nothing.

.EXAMPLE
./get-release.ps1 -Dest C:\Tools
./get-release.ps1 -Tag v2.56.1.windows.1 -Dest C:\Tools -WhatIf
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [string]$Tag,
    [string]$Dest = 'C:\Tools',
    [string]$Repo = 'nvimos/shuttlecraft',
    [switch]$SkipAttestation,
    [switch]$Setup,
    [switch]$Force
)
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'   # Invoke-WebRequest is many times slower with the bar

if (-not ('Shuttlecraft.Cpu' -as [type])) {
    Add-Type -Namespace Shuttlecraft -Name Cpu -MemberDefinition '[DllImport("kernel32.dll")] public static extern bool IsProcessorFeaturePresent(uint feature);'
}
if (-not [Shuttlecraft.Cpu]::IsProcessorFeaturePresent(40) -and -not $Force) {   # PF_AVX2_INSTRUCTIONS_AVAILABLE
    throw 'this CPU has no AVX2: release builds (x86-64-v3) stop with "illegal instruction" here. Build it yourself (make shuttlecraft), or -Force.'
}

$api = "https://api.github.com/repos/$Repo/releases/" + $(if ($Tag) { "tags/$Tag" } else { 'latest' })
$release = Invoke-RestMethod -Headers @{ 'User-Agent' = 'shuttlecraft-get-release' } $api
$asset = $release.assets | Where-Object { $_.name -like 'Shuttlecraft-*.7z' } | Select-Object -First 1
$sum = $release.assets | Where-Object { $_.name -eq "$($asset.name).sha256" } | Select-Object -First 1
if (-not $asset -or -not $sum) { throw "release $($release.tag_name) has no Shuttlecraft-*.7z with a .sha256" }

$tmp = Join-Path ([IO.Path]::GetTempPath()) "shuttlecraft-$($release.tag_name)"
New-Item -ItemType Directory -Force $tmp -WhatIf:$false | Out-Null
$file = Join-Path $tmp $asset.name
Invoke-WebRequest -Headers @{ 'User-Agent' = 'shuttlecraft-get-release' } $asset.browser_download_url -OutFile $file
Invoke-WebRequest -Headers @{ 'User-Agent' = 'shuttlecraft-get-release' } $sum.browser_download_url -OutFile "$file.sha256"
'downloaded {0} ({1:N0} MB)' -f $asset.name, ((Get-Item $file).Length / 1MB)

$want = ((Get-Content -Raw "$file.sha256") -split '\s+')[0].ToLower()
$have = (Get-FileHash -Algorithm SHA256 $file).Hash.ToLower()
if ($have -ne $want) { throw "sha256 mismatch for $($asset.name): $have, the release says $want" }
'  verified sha256'

if ($SkipAttestation) {
    '   skipped attestation (-SkipAttestation)'
} elseif (Get-Command gh -ErrorAction Ignore) {
    gh attestation verify $file --repo $Repo | Out-Null
    if ($LASTEXITCODE) { throw "attestation check failed for $($asset.name) (a release from before attestations: -SkipAttestation)" }
    '  verified attestation'
} else {
    '   skipped attestation (no gh)'
}

$7z = @("$env:ProgramFiles\7-Zip\7z.exe", (Get-Command 7z, 7za -ErrorAction Ignore | Select-Object -First 1).Source) |
    Where-Object { $_ -and (Test-Path $_) } | Select-Object -First 1
if (-not $7z) { throw 'no 7-Zip: winget install 7zip.7zip' }
if ($PSCmdlet.ShouldProcess($Dest, "unpack $($asset.name)")) {
    $root = Join-Path $Dest 'Shuttlecraft'
    $version = "$root-$($release.tag_name)"
    if (Test-Path -LiteralPath $version) { throw "$version is already there: delete it to unpack again" }
    $staging = Join-Path $Dest ".shuttlecraft-unpack-$PID"
    & $7z x -y -bso0 -bsp0 "-o$staging" $file
    if ($LASTEXITCODE) { throw "7-Zip failed on $file" }
    [IO.Directory]::Move((Join-Path $staging 'Shuttlecraft'), $version)
    [IO.Directory]::Delete($staging)
    'unpacked {0}' -f $version
    # Releases from before these steps don't carry the scripts.
    if (Test-Path -LiteralPath "$version\link-duplicates.ps1") { & "$version\link-duplicates.ps1" $version }
    if (Test-Path -LiteralPath "$version\use-version.ps1") {
        & "$version\use-version.ps1" -Link $root -Target $version
    } elseif (-not (Test-Path -LiteralPath $root)) {
        New-Item -ItemType Junction -Path $root -Target $version | Out-Null
    } else {
        throw "this release has no use-version.ps1: point $root at $version yourself"
    }
    if ($Setup) { & "$root\install-setup.ps1" -Dest $root } else { 'next: pwsh {0}' -f "$root\install-setup.ps1" }
}
Remove-Item -Recurse -Force $tmp -WhatIf:$false

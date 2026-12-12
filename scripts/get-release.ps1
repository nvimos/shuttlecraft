<#
.SYNOPSIS
Download a Shuttlecraft release, check it, and unpack it.

.DESCRIPTION
1. Stops when the CPU lacks AVX2: releases are built for x86-64-v3 (-Force to unpack anyway).
2. Downloads Shuttlecraft-<tag>.7z and its .sha256 (default: the newest release) to a temp folder.
3. Checks the SHA-256 against the .sha256 file; stops on a mismatch.
4. When gh is on PATH, checks the GitHub build attestation (which workflow run and commit built
   the file); stops when it fails. Releases from before attestations: -SkipAttestation.
5. Unpacks with 7-Zip into <Dest>, which gives <Dest>\Shuttlecraft. Over an existing one is an
   update: close every Git Bash first.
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
    & $7z x -y -bso0 -bsp0 "-o$Dest" $file
    if ($LASTEXITCODE) { throw "7-Zip failed on $file" }
    'unpacked {0}' -f (Join-Path $Dest 'Shuttlecraft')
    $root = Join-Path $Dest 'Shuttlecraft'
    # Releases from before the linking step don't carry the script.
    if (Test-Path -LiteralPath "$root\link-duplicates.ps1") { & "$root\link-duplicates.ps1" $root }
    if ($Setup) { & "$root\install-setup.ps1" -Dest $root } else { 'next: pwsh {0}' -f "$root\install-setup.ps1" }
}
Remove-Item -Recurse -Force $tmp -WhatIf:$false

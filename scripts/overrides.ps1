<#
  Replace upstream files in Shuttlecraft with the ones in overrides/. overrides.sha256 records the
  hash of each file as it was when the override was written. A file that no longer matches (or is
  gone) is still replaced, with a warning: upstream changed, so the override needs a review.
#>
param([Parameter(Mandatory)][string]$dest)
$ErrorActionPreference = 'Stop'
$src = Join-Path $PSScriptRoot '..' 'overrides'

foreach ($line in Get-Content (Join-Path $src 'overrides.sha256')) {
    if ($line -notmatch '^([0-9a-f]{64})\s+(.+)$') { continue }
    $want, $path = $Matches[1], $Matches[2]
    $new = Join-Path $src $path
    $old = Join-Path $dest $path
    $have = (Test-Path -LiteralPath $old) ? (Get-FileHash -LiteralPath $old).Hash.ToLower() : 'missing'
    # Already replaced: `make defaults` run again on the same tree.
    if ($have -ne (Get-FileHash -LiteralPath $new).Hash.ToLower()) {
        if ($have -ne $want) {
            $msg = "override ${path}: upstream file changed (recorded $($want.Substring(0, 12)), found $($have.Substring(0, [Math]::Min(12, $have.Length)))); replaced anyway, compare and update overrides.sha256"
            if ($env:GITHUB_ACTIONS) { "::warning::$msg" } else { Write-Warning $msg }
        }
        New-Item -ItemType Directory -Force (Split-Path $old) | Out-Null
        Copy-Item -Force -LiteralPath $new $old
    }
    "  override $path"
}

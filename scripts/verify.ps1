<#
.SYNOPSIS
Run the verify checks (scripts/verify/*.ps1) and keep the evidence.

.DESCRIPTION
Each check works in its own throwaway folder and writes one line per result: passed, failed or
skipped (with why). A run is kept as results/verify/<tag>/report-<n>.md and
result-<commit>-<n>.json (-dirty with uncommitted changes); <tag> is the branch without PR-.
Nothing is overwritten. A task box is ticked only for what a passed line really covered.
The approach is nvimos-ops' "Verify checks".

.EXAMPLE
./verify.ps1                       # every check, against out/Shuttlecraft
./verify.ps1 -Case install-setup    # one check (wildcards work)
#>
param(
    [string]$Case = '*',
    [string]$Tree,
    [string]$Work = 'D:\ws\tmp'
)
$ErrorActionPreference = 'Stop'
$repo = Split-Path $PSScriptRoot
$cases = @(Get-ChildItem "$PSScriptRoot\verify\$Case.ps1")
if (-not $cases) { throw "no check named $Case in scripts/verify" }

$tag = (git -C $repo branch --show-current) -replace '^PR-', ''
if (-not $tag) { $tag = 'detached' }
$commit = git -C $repo rev-parse --short HEAD
if (git -C $repo status --porcelain --untracked-files=no) { $commit += '-dirty' }
$dir = New-Item -ItemType Directory -Force "$repo\results\verify\$tag"
$n = 1 + (@(Get-ChildItem $dir -Filter 'report-*.md' | ForEach-Object { [int]($_.BaseName -replace '\D') }) + 0 | Measure-Object -Maximum).Maximum

$rows = foreach ($c in $cases) {
    $scratch = New-Item -ItemType Directory -Force (Join-Path $Work "verify-$($c.BaseName)-$PID")
    $ctx = @{ Repo = $repo; Tree = $Tree; Work = $scratch.FullName }
    try {
        $out = @(& $c.FullName $ctx)
    } catch {
        $out = @("failed $($_.Exception.Message)")
    } finally {
        Remove-Item -Recurse -Force $scratch -ErrorAction Ignore
    }
    foreach ($line in $out | Where-Object { $_ -match '^(passed|failed|skipped) ' }) {
        $result, $what = $line -split ' ', 2
        Write-Host ('{0,7} {1}: {2}' -f $result, $c.BaseName, $what)
        [pscustomobject]@{ case = $c.BaseName; result = $result; what = $what }
    }
}

$rows = @($rows)
ConvertTo-Json -InputObject $rows | Set-Content "$dir\result-$commit-$n.json"
$md = @("# Verify run $n", '', "$(Get-Date -Format 'yyyy-MM-dd HH:mm'), commit $commit, tree $Tree", '',
    '| result | check | what |', '|---|---|---|') + ($rows | ForEach-Object { "| $($_.result) | $($_.case) | $($_.what -replace '\|', '/') |" })
Set-Content "$dir\report-$n.md" $md
"report results/verify/$tag/report-$n.md"
if ($rows.result -contains 'failed') { exit 1 }

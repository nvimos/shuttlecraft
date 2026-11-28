<#
.SYNOPSIS
Write the Markdown report of one bench run from the rows it appended to results.csv.

.DESCRIPTION
Rows whose exe is under -Baseline (the installed Git) are the baseline. Every other row is
reported as a delta from the baseline row before it, so a target runs the installed case
first in each group (bench: bash, then git status; bench-git: fsmonitor off, then on).

.EXAMPLE
./bench-report.ps1 -Csv bench/results.csv -Run 2026-11-28_140322 -Target bench-git -Baseline 'C:/Program Files/Git'
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)] [string]$Csv,
    [Parameter(Mandatory)] [string]$Run,
    [Parameter(Mandatory)] [string]$Target,
    [string]$Baseline = "$env:ProgramFiles\Git"
)
$ErrorActionPreference = 'Stop'

$rows = @(Import-Csv $Csv | Where-Object { $_.run -eq $Run -and $_.target -eq $Target })
if (-not $rows) { throw "no rows for run $Run, target $Target in $Csv" }

$cpu = (Get-CimInstance Win32_Processor).Name.Trim()
$os = [Environment]::OSVersion.Version
$report = Join-Path (Split-Path $Csv) "report-$Run-$Target.md"
$base = ($Baseline -replace '\\', '/').TrimEnd('/')

$lines = @(
    "# $Target, $([datetime]::ParseExact($Run, 'yyyy-MM-dd_HHmmss', $null).ToString('yyyy-MM-dd HH:mm:ss'))"
    ''
    "- machine: $cpu, Windows $os"
    "- repo: $($rows[0].repo)"
    "- runs per case: $($rows[0].runs) (after one warm-up run)"
    "- baseline: the installed Git in $base; deltas are ms/run against it (negative = faster)"
    ''
    '| case | total ms | ms/run | delta ms/run | delta % | git |'
    '|---|---:|---:|---:|---:|---|'
)
$ref = $null
foreach ($r in $rows) {
    $ms = [double]$r.ms_per_run
    if (($r.exe -replace '\\', '/') -like "$base/*") {
        $ref = $ms
        $delta, $pct = 'baseline', ''
    } elseif ($null -eq $ref) {
        $delta, $pct = 'no baseline', ''
    } else {
        $delta = '{0:+0.0;-0.0;0.0}' -f ($ms - $ref)
        $pct = '{0:+0.0;-0.0;0.0}%' -f (($ms - $ref) / $ref * 100)
    }
    # 'git version 2.56.0.windows.2' -> '2.56.0.windows.2' (bash rows: 'GNU bash, version 5.3.15(2)-release' -> '5.3.15(2)-release')
    $ver = $r.version -match 'version (\S+)' ? $Matches[1] : $r.version
    $lines += "| $($r.case) | $($r.total_ms) | $($r.ms_per_run) | $delta | $pct | $ver |"
}
Set-Content -Path $report -Value $lines

'   wrote {0}' -f (Resolve-Path $report)
'appended {0}' -f (Resolve-Path $Csv)

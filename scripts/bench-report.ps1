<#
.SYNOPSIS
Write the Markdown report of one bench run from the rows it appended to results.csv.

.DESCRIPTION
Rows whose exe is under -Baseline (the installed Git) are the baseline. Every other row is
reported as a delta from the baseline row before it, so a target runs the installed case
first in each group (bench: bash, then git status; bench-git: fsmonitor off, then on).

The conditions of the run (CPU, cores, RAM, Windows build, the repo's drive, file system and
tracked-file count, the git options) go into the report header and, one row per run, into
runs.csv next to results.csv, so later runs can be compared with like.

.EXAMPLE
./bench-report.ps1 -Csv bench/results.csv -Run 2026-11-28_140322 -Target bench-git -Baseline 'C:/Program Files/Git' -Options '-c core.fscache=true'
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)] [string]$Csv,
    [Parameter(Mandatory)] [string]$Run,
    [Parameter(Mandatory)] [string]$Target,
    [string]$Baseline = "$env:ProgramFiles\Git",
    [string]$Options = ''
)
$ErrorActionPreference = 'Stop'

$rows = @(Import-Csv $Csv | Where-Object { $_.run -eq $Run -and $_.target -eq $Target })
if (-not $rows) { throw "no rows for run $Run, target $Target in $Csv" }

$proc = Get-CimInstance Win32_Processor | Select-Object -First 1
$cpu = $proc.Name.Trim()
$cores = '{0} cores / {1} threads' -f $proc.NumberOfCores, $proc.NumberOfLogicalProcessors
$ram = '{0:N0} GB' -f ((Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory / 1GB)
$os = [Environment]::OSVersion.Version
$repo = $rows[0].repo
# The repo's drive: file system and media type (SSD/HDD; unknown for a VHDX or network drive).
$fs = $media = 'unknown'
try {
    $letter = (Resolve-Path $repo).Drive.Name
    $fs = (Get-Volume -DriveLetter $letter).FileSystem
    $disk = Get-Partition -DriveLetter $letter | Get-Disk
    $media = (Get-PhysicalDisk | Where-Object DeviceId -eq "$($disk.Number)").MediaType ?? 'unknown'
} catch { }
$files = try { (git -C $repo ls-files | Measure-Object -Line).Lines } catch { 'unknown' }
$report = Join-Path (Split-Path $Csv) "report-$Run-$Target.md"
$base = ($Baseline -replace '\\', '/').TrimEnd('/')

[pscustomobject]@{ run = $Run; target = $Target; cpu = $cpu; cores = $cores; ram = $ram; os = "$os"; repo = $repo; fs = $fs; media = $media; files = $files; options = $Options } |
    Export-Csv -Append -NoTypeInformation -Path (Join-Path (Split-Path $Csv) 'runs.csv')

$lines = @(
    "# $Target, $([datetime]::ParseExact($Run, 'yyyy-MM-dd_HHmmss', $null).ToString('yyyy-MM-dd HH:mm:ss'))"
    ''
    "- machine: $cpu, $cores, $ram RAM, Windows $os"
    "- repo: $repo ($files tracked files, $fs, $media)"
    "- git options: $(if ($Options) { $Options } else { 'none' })"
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
'appended {0}' -f (Resolve-Path (Join-Path (Split-Path $Csv) 'runs.csv'))

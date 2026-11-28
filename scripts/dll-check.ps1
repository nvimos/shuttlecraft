<#
.SYNOPSIS
List the programs and DLLs in Shuttlecraft whose imported DLLs can't be found.

.DESCRIPTION
Reads each .exe and .dll in <Root>\ucrt64\bin and <Root>\usr\bin, takes the DLL names from its
import table (the PE file itself, no objdump needed), and reports a name that is neither in the
same folder nor in System32. A program in ucrt64\bin looks in ucrt64\bin, one in usr\bin in
usr\bin. api-ms-* and ext-ms-* are API sets the loader resolves, not files. Names in -Allow
(file of "<file> <dll>" lines, # comments) are known and not reported.
Prints "missing <file> needs <dll>" per gap; exit 1 if any.

.EXAMPLE
./dll-check.ps1 -Root C:\Tools\Shuttlecraft
#>
param(
    [Parameter(Mandatory)][string]$Root,
    [string]$Allow
)
$ErrorActionPreference = 'Stop'

# The DLL names in a PE file's import directory.
function Get-Imports([string]$File) {
    $b = [IO.File]::ReadAllBytes($File)
    if ($b.Length -lt 64 -or $b[0] -ne 0x4D -or $b[1] -ne 0x5A) { return }
    $pe = [BitConverter]::ToInt32($b, 0x3C)
    if ($pe -le 0 -or $pe + 24 -ge $b.Length -or [BitConverter]::ToUInt32($b, $pe) -ne 0x4550) { return }
    $sections = [BitConverter]::ToUInt16($b, $pe + 6)
    $optSize = [BitConverter]::ToUInt16($b, $pe + 20)
    $opt = $pe + 24
    $dirs = if ([BitConverter]::ToUInt16($b, $opt) -eq 0x20B) { $opt + 112 } else { $opt + 96 }
    $importRva = [BitConverter]::ToUInt32($b, $dirs + 8)
    if ($importRva -eq 0) { return }
    $sec = $opt + $optSize
    $toOffset = {
        param($rva)
        for ($i = 0; $i -lt $sections; $i++) {
            $s = $sec + 40 * $i
            $va = [BitConverter]::ToUInt32($b, $s + 12)
            $size = [Math]::Max([BitConverter]::ToUInt32($b, $s + 8), [BitConverter]::ToUInt32($b, $s + 16))
            if ($rva -ge $va -and $rva -lt $va + $size) { return [int]($rva - $va + [BitConverter]::ToUInt32($b, $s + 20)) }
        }
        return -1
    }
    $d = & $toOffset $importRva
    while ($d -ge 0 -and $d + 20 -le $b.Length) {
        $nameRva = [BitConverter]::ToUInt32($b, $d + 12)
        if ($nameRva -eq 0) { break }
        $n = & $toOffset $nameRva
        if ($n -lt 0) { break }
        $end = [Array]::IndexOf($b, [byte]0, $n)
        [Text.Encoding]::ASCII.GetString($b, $n, $end - $n)
        $d += 20
    }
}

$allowed = @{}
if ($Allow -and (Test-Path $Allow)) {
    Get-Content $Allow | Where-Object { $_ -and $_ -notmatch '^\s*#' } | ForEach-Object { $allowed[($_ -replace '\s+', ' ').Trim().ToLower()] = $true }
}
$sys = Join-Path $env:SystemRoot 'System32'
$found = 0
foreach ($dir in 'ucrt64\bin', 'usr\bin') {
    $full = Join-Path $Root $dir
    if (-not (Test-Path $full)) { continue }
    $have = @{}
    Get-ChildItem $full -File -Filter *.dll | ForEach-Object { $have[$_.Name.ToLower()] = $true }
    foreach ($f in Get-ChildItem $full -File | Where-Object { $_.Extension -in '.exe', '.dll' }) {
        foreach ($dll in Get-Imports $f.FullName | Sort-Object -Unique) {
            $l = $dll.ToLower()
            if ($l -like 'api-ms-*' -or $l -like 'ext-ms-*' -or $have[$l] -or (Test-Path (Join-Path $sys $dll))) { continue }
            if ($allowed["$($f.Name.ToLower()) $l"]) { continue }
            'missing {0}/{1} needs {2}' -f ($dir -replace '\\', '/'), $f.Name, $dll
            $found++
        }
    }
}
if ($found) { exit 1 }

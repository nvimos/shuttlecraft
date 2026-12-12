<#
.SYNOPSIS
Hardlink the byte-identical programs of a Shuttlecraft folder to each other.

.DESCRIPTION
7z cannot store hardlinks, so an unpacked Shuttlecraft holds ~150 copies of the MSYS git.exe and
some other duplicates (~700 MB). Only .exe and .dll files of 100 KB or more are linked (nothing
that gets edited), and only to a file with the same SHA-256, so nothing runs a different binary.
A file that cannot be linked (exFAT, in use) stays a copy.

-Unlink turns the links back into separate copies. Run it before writing over files in a linked
folder (robocopy, cp): writing into one name of a link changes all of them. 7z is safe, it
replaces files.
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [string]$Dest = $PSScriptRoot,
    [switch]$Unlink
)
$ErrorActionPreference = 'Stop'
if (-not (Test-Path -LiteralPath $Dest)) { return }

$files = Get-ChildItem -LiteralPath $Dest -Recurse -File -Force |
    Where-Object { $_.Extension -in '.exe', '.dll' -and $_.Length -ge 100KB }

if ($Unlink) {
    $linked = @($files | Where-Object LinkType -eq 'HardLink')
    if ($linked -and $PSCmdlet.ShouldProcess($Dest, "copy $($linked.Count) linked files apart")) {
        foreach ($f in $linked) {
            $tmp = $f.FullName + '.copy'
            Copy-Item -Force -LiteralPath $f.FullName -Destination $tmp
            Move-Item -Force -LiteralPath $tmp -Destination $f.FullName
        }
        'unlinked {0}' -f $linked.Count
    }
    return
}

$count = 0; $saved = 0; $failed = 0
foreach ($size in $files | Group-Object Length | Where-Object Count -gt 1) {
    $same = $size.Group | ForEach-Object { [pscustomobject]@{ Path = $_.FullName; Hash = (Get-FileHash -LiteralPath $_.FullName).Hash } } |
        Group-Object Hash | Where-Object Count -gt 1
    foreach ($g in $same) {
        $keep = $g.Group[0].Path
        # Names that are links to $keep already (a second run).
        $done = @(fsutil hardlink list $keep 2>$null | ForEach-Object { (Split-Path -Qualifier $keep) + $_ })
        foreach ($f in $g.Group | Select-Object -Skip 1) {
            if ($f.Path -in $done -or -not $PSCmdlet.ShouldProcess($f.Path, "link to $keep")) { continue }
            # Link under a temporary name first: the copy is only replaced once the link exists.
            $tmp = $f.Path + '.link'
            try {
                New-Item -ItemType HardLink -Path $tmp -Target ([WildcardPattern]::Escape($keep)) | Out-Null
                Move-Item -Force -LiteralPath $tmp -Destination $f.Path
                $count++; $saved += [long]$size.Name
            } catch {
                Remove-Item -Force -LiteralPath $tmp -ErrorAction Ignore
                $failed++
            }
        }
    }
}
if ($count) { 'linked {0} ({1:N0} MB saved)' -f $count, ($saved / 1MB) }
if ($failed) { Write-Warning "$failed duplicates stay copies (no hardlinks on this drive, or in use)" }

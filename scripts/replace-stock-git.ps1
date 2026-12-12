<#
  Put our git where build-extra's PortableGit still has the SDK's MSYS build: usr/bin and
  usr/lib/git-core. A program there with the same name in ucrt64 is overwritten with ours; its
  DLLs are copied next to it. link-duplicates.ps1 turns the copies into hardlinks afterwards.
#>
param([Parameter(Mandatory)][string]$dest)
$ErrorActionPreference = 'Stop'
$exec = Join-Path $dest 'ucrt64/libexec/git-core'
$bin = Join-Path $dest 'ucrt64/bin'
$git = Join-Path $bin 'git.exe'
$stock = (Get-FileHash -LiteralPath $git).Hash

foreach ($dir in 'usr/bin', 'usr/lib/git-core') {
    $path = Join-Path $dest $dir
    $n = 0; $kept = @()
    foreach ($old in Get-ChildItem -File -Path $path -Filter 'git*.exe' -ErrorAction Ignore) {
        # A builtin (git-add.exe) has no file of its own in ucrt64 when the build skips dashed
        # builtins: git.exe serves it under that name.
        $new = Join-Path $exec $old.Name
        if (-not (Test-Path -LiteralPath $new)) { $new = Join-Path $bin $old.Name }
        if (-not (Test-Path -LiteralPath $new)) {
            $name = $old.BaseName -replace '^git-'
            if ((& $git --list-cmds=builtins) -notcontains $name) { $kept += $old.Name; continue }
            $new = $git
        }
        Remove-Item -Force -LiteralPath $old.FullName
        Copy-Item -LiteralPath $new -Destination $old.FullName
        $n++
    }
    if ($n) {
        foreach ($dll in Get-ChildItem -File -Path $exec -Filter '*.dll') {
            if (-not (Test-Path -LiteralPath (Join-Path $path $dll.Name))) { Copy-Item -LiteralPath $dll.FullName $path }
        }
    }
    '  replaced {0} in {1}' -f $n, $dir
    if ($kept) { '      kept {0} (no build of ours: {1})' -f $kept.Count, ($kept -join ' ') }
}

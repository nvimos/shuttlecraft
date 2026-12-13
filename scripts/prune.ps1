<#
  Take the GUI and Perl out of an assembled Shuttlecraft: Tcl/Tk, git gui, gitk, gitweb, the askpass and
  credential dialogs, Git Credential Manager, mintty with git-bash.exe, Python's tkinter, and
  moreutils' parallel. build-extra's PortableGit brings these in, so they are removed here instead
  of depending on the file list of a repo we do not own. Also sets the console-only credential
  helper. Safe to run again.
#>
param([Parameter(Mandatory)][string]$dest)
$ErrorActionPreference = 'Stop'
if (-not (Test-Path -LiteralPath (Join-Path $dest 'usr/bin'))) { throw "not a Shuttlecraft: $dest" }

$paths = @(
    # Tcl/Tk and what runs on it
    'ucrt64/bin/tcl86.dll', 'ucrt64/bin/tk86.dll', 'ucrt64/bin/tclsh*.exe', 'ucrt64/bin/wish*.exe'
    'ucrt64/bin/sqlite3_analyzer*', 'ucrt64/lib/tcl8*', 'ucrt64/lib/tk8*', 'ucrt64/lib/tcl*Config.sh', 'ucrt64/lib/tk*Config.sh'
    'ucrt64/share/aclocal/tcl*.m4', 'ucrt64/libexec/git-core/tcl86.dll', 'ucrt64/libexec/git-core/tk86.dll'
    # extensions bundled with Tcl
    '*/lib/dde1*', '*/lib/reg1*', '*/lib/itcl*', '*/lib/tdbc*', '*/lib/thread[0-9]*', 'ucrt64/lib/sqlite3.*'
    'usr/bin/libtcl8*.dll', 'usr/bin/libtk8*.dll', 'usr/bin/tclsh*.exe', 'usr/bin/expect*', 'usr/lib/tcl8*', 'usr/lib/tk8*'
    'ucrt64/lib/python3*/tkinter', 'ucrt64/lib/python3*/idlelib', 'ucrt64/lib/python3*/turtledemo'
    'ucrt64/lib/python3*/turtle.py', 'ucrt64/lib/python3*/lib-dynload/_tkinter*'
    # OpenEXR's Python bindings (no Python to load them)
    'ucrt64/bin/libPyImath_Python*.dll'
    # tig comes with Git for Windows' PortableGit; left out (openspec trim-tools)
    'usr/bin/tig.exe', 'etc/tigrc', 'usr/share/tig', 'usr/share/man/man1/tig*', 'usr/share/man/man5/tigrc*'
    # git gui, gitk, gitweb
    'cmd/git-gui.exe', 'cmd/gitk.exe'
    'ucrt64/bin/gitk', 'ucrt64/libexec/git-core/git-gui*', 'ucrt64/share/git-gui', 'ucrt64/share/gitk', 'ucrt64/share/gitweb'
    'usr/bin/gitk', 'usr/lib/git-core/git-gui*', 'usr/share/git-gui', 'usr/share/gitk', 'usr/share/gitweb'
    '*/share/man/man1/git-gui.1*', '*/share/man/man1/gitk.1*', '*/share/man/man1/gitweb*', '*/share/man/man5/gitweb*'
    '*/share/man/man1/tclsh*', '*/share/man/man1/wish*', '*/share/man/man1/git-bash.1*'
    # dialogs and Git Credential Manager (with its .NET GUI libraries)
    'ucrt64/bin/git-askpass.exe', 'ucrt64/bin/git-askyesno.exe', 'ucrt64/bin/git-credential-helper-selector.exe'
    'ucrt64/bin/git-credential-manager*', 'ucrt64/bin/av_libglesv2.dll', 'ucrt64/bin/libSkiaSharp.dll'
    'ucrt64/bin/libHarfBuzzSharp.dll', 'ucrt64/bin/msalruntime.dll'
    'ucrt64/libexec/git-core/av_libglesv2.dll', 'ucrt64/libexec/git-core/libSkiaSharp.dll'
    'ucrt64/libexec/git-core/libHarfBuzzSharp.dll', 'ucrt64/libexec/git-core/msalruntime.dll', 'ucrt64/doc/git-credential-manager'
    # the terminal window: Windows Terminal runs bin\bash.exe
    'git-bash.exe', 'usr/bin/mintty.exe', 'etc/minttyrc', 'ucrt64/share/git/edit-git-bash.exe'
    # moreutils' parallel (GNU parallel is not installed either)
    'usr/bin/parallel.exe'
)
$n = 0
foreach ($p in $paths) {
    foreach ($item in @(Get-Item -Force -Path (Join-Path $dest $p) -ErrorAction Ignore)) {
        Remove-Item -Recurse -Force -LiteralPath $item.FullName
        $n++
    }
}
'  pruned {0} GUI files and folders' -f $n

# No Perl (packages.perl.md): the interpreter, its libraries and every script that needs it.
$perl = @(
    'usr/bin/perl*.exe', 'usr/bin/msys-perl*.dll', 'usr/bin/msys-svn_swig_perl*', 'usr/bin/core_perl'
    'usr/bin/vendor_perl', 'usr/bin/site_perl', 'usr/lib/perl5', 'usr/share/perl5'
    'ucrt64/bin/perl*', 'ucrt64/lib/perl5', 'ucrt64/share/perl5'
)
$m = 0
foreach ($p in $perl) {
    foreach ($item in @(Get-Item -Force -Path (Join-Path $dest $p) -ErrorAction Ignore)) {
        Remove-Item -Recurse -Force -LiteralPath $item.FullName
        $m++
    }
}
foreach ($dir in 'usr/bin', 'usr/lib/git-core', 'usr/libexec/git-core', 'ucrt64/bin', 'ucrt64/libexec/git-core') {
    $scripts = Get-ChildItem -File -Path (Join-Path $dest $dir) -ErrorAction Ignore |
        Where-Object { $_.Extension -notin '.exe', '.dll' -and "$(Get-Content -LiteralPath $_.FullName -TotalCount 1)" -match '^#!.*\bperl' }
    foreach ($script in $scripts) { Remove-Item -Force -LiteralPath $script.FullName; $m++ }
}
'  pruned {0} Perl files and folders' -f $m

$list = Join-Path $dest 'etc/package-versions.txt'
if (Test-Path -LiteralPath $list) {
    $gone = '^(mingw-w64-ucrt-x86_64-)?(tcl|tk|git-gui|git-credential-manager|mintty|expect|parallel|cloc|tig|perl(-\S+)?) '
    Set-Content -LiteralPath $list -Value @(Get-Content -LiteralPath $list | Where-Object { $_ -notmatch $gone })
}

# release.sh sets credential.helper=helper-selector, a dialog. Windows Credential Manager, no GUI.
$config = Join-Path $dest 'etc/gitconfig'
if (Test-Path -LiteralPath $config) {
    git config -f $config --replace-all credential.helper wincred
    if ($LASTEXITCODE) { throw "cannot set credential.helper in $config" }
    '     set credential.helper=wincred'
}

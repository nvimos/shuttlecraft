<#
.SYNOPSIS
Point the Shuttlecraft folder at one installed version.

.DESCRIPTION
Each version lives in its own folder (Shuttlecraft-<version>) and <Link> (Shuttlecraft) is a
directory junction to one of them, so PATH, the Terminal profile and Defender keep one path.
A junction needs no admin rights. Switching back is the same command with the older folder.

A <Link> that is still a real folder (installed before this) is first renamed to
<Link>-previous. Windows refuses that rename while something runs from it: close it all once.

Programs already running from the old version keep their files, but what they load later comes
from the new one. Restart your terminals after switching.

.EXAMPLE
./use-version.ps1 -Link C:\Tools\Shuttlecraft -Target C:\Tools\Shuttlecraft-v2.56.1.windows.2
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory)][string]$Link,
    [Parameter(Mandatory)][string]$Target
)
$ErrorActionPreference = 'Stop'
$Link = [IO.Path]::GetFullPath($Link).TrimEnd('\')
$Target = [IO.Path]::GetFullPath($Target).TrimEnd('\')
if (-not (Test-Path -LiteralPath "$Target\cmd\git.exe")) { throw "not a Shuttlecraft: $Target" }
if ($Link -eq $Target) { throw "the link and its target are the same folder: $Link" }

$item = Get-Item -LiteralPath $Link -Force -ErrorAction Ignore
if ($item -and $item.LinkType -ne 'Junction') {
    $old = "$Link-previous"
    if (Test-Path -LiteralPath $old) { throw "$old exists: delete or rename it first" }
    if ($PSCmdlet.ShouldProcess($Link, "rename to $old")) {
        try { [IO.Directory]::Move($Link, $old) }
        catch { throw "cannot rename $Link, close what runs from it: $($_.Exception.Message)" }
        '  renamed {0}' -f $old
    }
    $item = $null
}
if ($PSCmdlet.ShouldProcess($Link, "point to $Target")) {
    # Directory.Delete without recursion removes the junction only, never what it points to.
    # (Remove-Item -Recurse on a junction is not to be trusted with that.)
    if ($item) { [IO.Directory]::Delete($Link) }
    New-Item -ItemType Junction -Path $Link -Target $Target | Out-Null
    '   linked {0} -> {1}' -f $Link, $Target
}

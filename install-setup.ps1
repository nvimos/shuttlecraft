<#
.SYNOPSIS
Hook an installed Shuttlecraft into Windows: user PATH and a Windows Terminal profile.

.DESCRIPTION
- Adds <Dest>\cmd to the user PATH (cmd\git.exe is the wrapper that finds the real git).
  The machine PATH comes first, so while the winget Git is installed its C:\Program Files\Git\cmd
  still wins: uninstall it (winget uninstall --id Git.Git -e) to switch.
- Writes a Windows Terminal profile fragment (a separate file Terminal merges in), so
  settings.json is not touched: %LOCALAPPDATA%\Microsoft\Windows Terminal\Fragments\Shuttlecraft.
Defender exclusions are not set here: they live in the setup repo's local.psd1 (make defender).
Changes nothing that is already in place. -WhatIf shows what it would do.

In a release archive this script sits at the top of the Shuttlecraft folder, and -Dest defaults
to that folder.

.EXAMPLE
./install-setup.ps1 -Dest A:\applications\Shuttlecraft -WhatIf
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [string]$Dest = $PSScriptRoot
)
$ErrorActionPreference = 'Stop'
$Dest = [IO.Path]::GetFullPath($Dest).TrimEnd('\')
if (-not (Test-Path "$Dest\cmd\git.exe")) { throw "no Shuttlecraft in $Dest (missing cmd\git.exe); run make install first" }

# User PATH
$cmd = "$Dest\cmd"
$path = [Environment]::GetEnvironmentVariable('Path', 'User')
$parts = @($path -split ';' | Where-Object { $_ })
if ($cmd -in $parts) {
    # already there: nothing to report
} elseif ($PSCmdlet.ShouldProcess('user PATH', "add $cmd")) {
    [Environment]::SetEnvironmentVariable('Path', (($parts + $cmd) -join ';'), 'User')
    ' added {0} to the user PATH' -f $cmd
}

# Windows Terminal profile fragment
$dir = Join-Path $env:LOCALAPPDATA 'Microsoft\Windows Terminal\Fragments\Shuttlecraft'
$file = Join-Path $dir 'shuttlecraft.json'
$profile = [ordered]@{
    profiles = @([ordered]@{
            name              = 'Shuttlecraft'
            commandline       = "`"$Dest\bin\bash.exe`" -i -l"
            icon              = "$Dest\ucrt64\share\git\git-for-windows.ico"
            startingDirectory = '%USERPROFILE%'
        })
}
$json = $profile | ConvertTo-Json -Depth 4
if ((Test-Path $file) -and ((Get-Content -Raw $file).Trim() -eq $json.Trim())) {
    # same profile already there
} elseif ($PSCmdlet.ShouldProcess($file, 'write Windows Terminal profile')) {
    New-Item -ItemType Directory -Force $dir | Out-Null
    Set-Content -Path $file -Value $json
    '   wrote {0}' -f $file
}

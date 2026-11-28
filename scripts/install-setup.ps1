<#
.SYNOPSIS
Hook an installed Shuttlecraft into Windows (user PATH, Windows Terminal profile), or undo it.

.DESCRIPTION
- Adds <Dest>\cmd to the user PATH (cmd\git.exe is the wrapper that finds the real git) and
  prints the change as + / - lines. The machine PATH comes first, so while Git for Windows is
  installed its C:\Program Files\Git\cmd still wins: it warns and prints the winget line.
- Writes a Windows Terminal profile fragment (a separate file Terminal merges in), so
  settings.json is not touched: %LOCALAPPDATA%\Microsoft\Windows Terminal\Fragments\Shuttlecraft.
- Warns when the CPU lacks AVX2: release builds target x86-64-v3 and won't run there.
-Uninstall removes both again (the folder itself is yours to delete; nothing else is left).
Defender exclusions are not set here (see the README's Windows notes).
Changes nothing that is already in place. -WhatIf shows the PATH change and writes nothing.

In a release archive this script sits at the top of the Shuttlecraft folder, and -Dest defaults
to that folder.

.EXAMPLE
./install-setup.ps1 -Dest A:\applications\Shuttlecraft -WhatIf
./install-setup.ps1 -Uninstall
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [string]$Dest = $PSScriptRoot,
    [switch]$Uninstall
)
$ErrorActionPreference = 'Stop'
$Dest = [IO.Path]::GetFullPath($Dest).TrimEnd('\')
if (-not $Uninstall -and -not (Test-Path "$Dest\cmd\git.exe")) { throw "no Shuttlecraft in $Dest (missing cmd\git.exe); run make install first" }

$cmd = "$Dest\cmd"
$dir = Join-Path $env:LOCALAPPDATA 'Microsoft\Windows Terminal\Fragments\Shuttlecraft'
$file = Join-Path $dir 'shuttlecraft.json'

# Preflight warnings (install only).
if (-not $Uninstall) {
    $gfw = (Get-ItemProperty -ErrorAction Ignore 'HKLM:\SOFTWARE\GitForWindows').InstallPath
    $machine = [Environment]::GetEnvironmentVariable('Path', 'Machine') -split ';' | Where-Object { $_ -like '*\Git\cmd' -and $_ -notlike "$Dest*" }
    if ($gfw -or $machine) {
        'warning Git for Windows ({0}) comes first: the machine PATH wins over the user PATH. To switch: winget uninstall --id Git.Git -e' -f ($gfw ?? ($machine | Select-Object -First 1))
    }
    if (-not ('Shuttlecraft.Cpu' -as [type])) {
        Add-Type -Namespace Shuttlecraft -Name Cpu -MemberDefinition '[DllImport("kernel32.dll")] public static extern bool IsProcessorFeaturePresent(uint feature);'
    }
    if (-not [Shuttlecraft.Cpu]::IsProcessorFeaturePresent(40)) {   # PF_AVX2_INSTRUCTIONS_AVAILABLE
        'warning this CPU has no AVX2: release builds (x86-64-v3) stop with "illegal instruction" here. Build it yourself (make shuttlecraft, -march=native).'
    }
}

# User PATH: the change as + / - lines, then write it.
$path = [Environment]::GetEnvironmentVariable('Path', 'User')
$parts = @($path -split ';' | Where-Object { $_ })
$new = if ($Uninstall) { @($parts | Where-Object { $_.TrimEnd('\') -ne $cmd }) } elseif ($cmd -in $parts) { $parts } else { $parts + $cmd }
if ($new.Count -ne $parts.Count) {
    $parts | Where-Object { $_ -notin $new } | ForEach-Object { 'user PATH - {0}' -f $_ }
    $new | Where-Object { $_ -notin $parts } | ForEach-Object { 'user PATH + {0}' -f $_ }
    if ($PSCmdlet.ShouldProcess('user PATH', $(if ($Uninstall) { "remove $cmd" } else { "add $cmd" }))) {
        [Environment]::SetEnvironmentVariable('Path', ($new -join ';'), 'User')
        if ($Uninstall) { ' removed {0} from the user PATH' -f $cmd } else { '   added {0} to the user PATH' -f $cmd }
    }
}

# Windows Terminal profile fragment.
if ($Uninstall) {
    if ((Test-Path $dir) -and $PSCmdlet.ShouldProcess($dir, 'remove Windows Terminal profile')) {
        Remove-Item -Recurse -Force $dir
        ' removed {0}' -f $dir
    }
    return
}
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

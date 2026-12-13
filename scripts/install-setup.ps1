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
- -Defender (opt-in, needs an elevated shell) excludes the <Dest> folder and the programs a
  shell starts in a loop from Defender scanning: Defender then no longer checks what runs from
  there. Only entries inside <Dest> are added; your workspaces and home folder are left alone.
-Uninstall removes all of it again (the folder itself is yours to delete; nothing else is left).
It removes the Defender entries for <Dest> whether this script or you added them, and only when
elevated; otherwise it says so.
Changes nothing that is already in place. -WhatIf shows the changes and writes nothing.

In a release archive this script sits at the top of the Shuttlecraft folder, and -Dest defaults
to that folder.

.EXAMPLE
./install-setup.ps1 -Dest A:\applications\Shuttlecraft -WhatIf
./install-setup.ps1 -Defender          # elevated
./install-setup.ps1 -Uninstall
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [string]$Dest = $PSScriptRoot,
    [switch]$Uninstall,
    [switch]$Defender
)
$ErrorActionPreference = 'Stop'
$Dest = [IO.Path]::GetFullPath($Dest).TrimEnd('\')
if (-not $Uninstall -and -not (Test-Path "$Dest\cmd\git.exe")) { throw "no Shuttlecraft in $Dest (missing cmd\git.exe); run make install first" }
$elevated = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
# Before any change: -Defender without the rights to do it stops here.
if ($Defender -and -not $elevated -and -not $WhatIfPreference) {
    throw "-Defender needs an elevated shell. As admin: pwsh `"$PSCommandPath`" -Dest `"$Dest`" -Defender$(if ($Uninstall) { ' -Uninstall' })"
}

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
# Read and write the registry value as it is: [Environment] would expand %VARIABLES% in it and
# store the result as a plain string.
$key = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey('Environment', $true)
$path = $key.GetValue('Path', '', 'DoNotExpandEnvironmentNames')
$kind = if ($null -ne $key.GetValue('Path')) { $key.GetValueKind('Path') } else { 'ExpandString' }
# Empty entries (a trailing ;) are kept, so that uninstall gives back the same text.
$parts = @(if ($path) { $path -split ';' })
$new = if ($Uninstall) { @($parts | Where-Object { $_.TrimEnd('\') -ne $cmd }) } elseif ($cmd -in $parts) { $parts } else { $parts + $cmd }
if ($new.Count -ne $parts.Count) {
    $parts | Where-Object { $_ -notin $new } | ForEach-Object { 'user PATH - {0}' -f $_ }
    $new | Where-Object { $_ -notin $parts } | ForEach-Object { 'user PATH + {0}' -f $_ }
    if ($PSCmdlet.ShouldProcess('user PATH', $(if ($Uninstall) { "remove $cmd" } else { "add $cmd" }))) {
        $key.SetValue('Path', ($new -join ';'), $kind)
        # Removing a variable that is not there tells running programs the environment changed.
        [Environment]::SetEnvironmentVariable('SHUTTLECRAFT_SETUP', $null, 'User')
        if ($Uninstall) { ' removed {0} from the user PATH' -f $cmd } else { '   added {0} to the user PATH' -f $cmd }
    }
}

# Defender exclusions: the folder, and as processes the programs a shell starts in a loop. All
# inside $Dest, so -Uninstall removes exactly these. Excluding the home folder or a whole drive
# would stop scanning Downloads and browser caches, so that is refused.
if ($Defender -or $Uninstall) {
    if ($Defender -and -not $Uninstall -and ($Dest -eq $env:USERPROFILE -or $Dest -match '^[A-Za-z]:$')) {
        throw "-Defender will not exclude $Dest; install Shuttlecraft in a folder of its own"
    }
    $want = @{
        Path    = @($Dest)
        Process = @('cmd\git.exe', 'ucrt64\bin\git.exe', 'bin\bash.exe', 'bin\sh.exe', 'usr\bin\bash.exe', 'usr\bin\sh.exe' | ForEach-Object { "$Dest\$_" })
    }
    if (-not $Uninstall) {
        $want.Path + $want.Process | Where-Object { -not (Test-Path -LiteralPath $_) } | ForEach-Object { Write-Warning "not found: $_" }
    }
    if (-not $elevated) {
        if ($Uninstall) { 'skipped Defender exclusions (not elevated); if you added any, run -Uninstall again as admin' }
        else { foreach ($kind in 'Path', 'Process'){ $want[$kind] | ForEach-Object { 'Defender + {0} {1}' -f $kind.ToLower(), $_ } } }
    } else {
        try {
            $pref = Get-MpPreference
            foreach ($kind in 'Path', 'Process') {
                $have = @($pref."Exclusion$kind")
                $change = @($want[$kind] | Where-Object { ($_ -in $have) -eq [bool]$Uninstall })
                if (-not $change) { continue }
                $sign = $Uninstall ? '-' : '+'
                $change | ForEach-Object { 'Defender {0} {1} {2}' -f $sign, $kind.ToLower(), $_ }
                if ($PSCmdlet.ShouldProcess("Defender Exclusion$kind", "$sign $($change.Count) entries")) {
                    $arg = @{ "Exclusion$kind" = $change }
                    if ($Uninstall) { Remove-MpPreference @arg } else { Add-MpPreference @arg }
                    $now = @((Get-MpPreference)."Exclusion$kind")
                    $left = @($change | Where-Object { ($_ -in $now) -eq [bool]$Uninstall })
                    if ($left) { Write-Warning "Defender did not change (policy or tamper protection?): $($left -join ', ')" }
                }
            }
        } catch {
            # A requested change that failed is an error; an uninstall goes on without Defender.
            if ($Defender) { throw }
            Write-Warning "Defender exclusions not checked: $($_.Exception.Message)"
        }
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

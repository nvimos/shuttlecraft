<#
.SYNOPSIS
Create, mount or unmount a Dev Drive (ReFS, Defender performance mode) in a VHDX file.

.DESCRIPTION
For builds on a disk that can't hold one itself (H: is exFAT: no hard links, no owners).
Asks for elevation itself (one UAC prompt); -WhatIf runs without it.
A VHDX does not stay attached across a reboot: run -Action mount again after one.

.EXAMPLE
./devdrive.ps1 -Action create -WhatIf
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [ValidateSet('create', 'mount', 'unmount')]
    [string]$Action = 'mount',
    [string]$Path = 'H:\vhd\devdrive.vhdx',
    [ValidateRange(50, 2048)]  # Dev Drive minimum is 50 GB
    [int]$SizeGB = 64,
    [ValidatePattern('^[D-Z]$')]
    [string]$Letter = 'D',
    [string]$Label = 'dev',
    [string]$LogPath  # set by the elevated copy of this script
)
$ErrorActionPreference = 'Stop'
$Path = [IO.Path]::GetFullPath($Path)  # diskpart wants H:\..., not H:/...

$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
    [Security.Principal.WindowsBuiltInRole]::Administrator)

# Not elevated: rerun this script elevated, then print what it logged.
if (-not $isAdmin -and -not $WhatIfPreference) {
    $log = New-TemporaryFile
    $argv = @('-NoProfile', '-File', $PSCommandPath, '-Action', $Action, '-Path', $Path,
        '-SizeGB', $SizeGB, '-Letter', $Letter, '-Label', $Label, '-LogPath', $log.FullName)
    $p = Start-Process pwsh.exe -Verb RunAs -Wait -PassThru -WindowStyle Hidden -ArgumentList $argv
    Get-Content $log
    Remove-Item $log
    exit $p.ExitCode
}

function Write-Log([string]$Line) {
    if ($LogPath) { Add-Content -Path $LogPath -Value $Line } else { $Line }
}

function Invoke-DiskPart([string[]]$Lines) {
    $script = New-TemporaryFile
    Set-Content -Path $script -Value $Lines -Encoding ascii
    try {
        $out = diskpart.exe /s $script.FullName
        if ($LASTEXITCODE) { throw "diskpart failed ($LASTEXITCODE):`n$($out -join "`n")" }
    } finally { Remove-Item $script }
}

$drive = "${Letter}:"
try {
    switch ($Action) {
        'create' {
            if (Test-Path $Path) { throw "$Path exists; use -Action mount" }
            if (Test-Path "$drive\") { throw "drive $drive is in use" }
            if ($PSCmdlet.ShouldProcess($Path, "create a $SizeGB GB Dev Drive mounted as $drive")) {
                New-Item -ItemType Directory -Force (Split-Path $Path) | Out-Null
                Invoke-DiskPart @(
                    "create vdisk file=`"$Path`" maximum=$($SizeGB * 1024) type=expandable"
                    "select vdisk file=`"$Path`""
                    'attach vdisk'
                    'convert gpt'
                    'create partition primary'
                    "assign letter=$Letter"
                )
                Format-Volume -DriveLetter $Letter -DevDrive -FileSystem ReFS -NewFileSystemLabel $Label -Confirm:$false | Out-Null
                Write-Log "created $drive $Path"
            }
        }
        'mount' {
            if (Test-Path "$drive\") { break }
            if ($PSCmdlet.ShouldProcess($Path, "attach as $drive")) {
                Invoke-DiskPart @("select vdisk file=`"$Path`"", 'attach vdisk')
                if (-not (Test-Path "$drive\")) {
                    $disk = Get-DiskImage -ImagePath $Path | Get-Disk
                    Get-Partition -DiskNumber $disk.Number | Where-Object Type -EQ 'Basic' |
                        Set-Partition -NewDriveLetter $Letter
                }
                Write-Log "mounted $drive $Path"
            }
        }
        'unmount' {
            if ($PSCmdlet.ShouldProcess($Path, 'detach')) {
                Invoke-DiskPart @("select vdisk file=`"$Path`"", 'detach vdisk')
                Write-Log "unmounted $drive $Path"
            }
        }
    }
} catch {
    Write-Log "failed $_"
    exit 1
}

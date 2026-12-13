# defender-exclusions 3.2: add, read back, remove. Needs an elevated shell; changes Defender for
# the duration, only for entries inside a throwaway folder.
param($ctx)
$me = [Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()
if (-not $me.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) { return 'skipped not elevated: run make verify case=defender as admin' }
$dest = Join-Path $ctx.Work 'Shuttlecraft'
New-Item -ItemType Directory -Force "$dest\cmd" | Out-Null
Set-Content "$dest\cmd\git.exe" 'stand-in'
$appdata = $env:LOCALAPPDATA
$key = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey('Environment', $true)
$before = $key.GetValue('Path', '', 'DoNotExpandEnvironmentNames'); $kind = $key.GetValueKind('Path')
try {
    $env:LOCALAPPDATA = Join-Path $ctx.Work 'appdata'
    & "$($ctx.Repo)\scripts\install-setup.ps1" -Dest $dest -Defender -WarningAction Ignore | Out-Null
    if ($dest -in (Get-MpPreference).ExclusionPath) { 'passed the folder is excluded' } else { 'failed the folder is not excluded' }
    & "$($ctx.Repo)\scripts\install-setup.ps1" -Dest $dest -Uninstall | Out-Null
    $left = @((Get-MpPreference).ExclusionPath) + @((Get-MpPreference).ExclusionProcess) -like "$dest*"
    if ($left) { "failed $($left.Count) exclusions left" } else { 'passed uninstall removes every exclusion' }
} finally {
    $env:LOCALAPPDATA = $appdata
    $key.SetValue('Path', $before, $kind); $key.Close()
}

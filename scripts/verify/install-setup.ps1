# reversible-install-setup 4.1: install-setup then -Uninstall leaves the user PATH and the Terminal
# fragments as before. The Terminal folder is a throwaway one; the user PATH is the real one for a
# few seconds, and its raw registry value and kind are put back whatever happens.
param($ctx)
$dest = Join-Path $ctx.Work 'Shuttlecraft'
New-Item -ItemType Directory -Force "$dest\cmd" | Out-Null
Set-Content "$dest\cmd\git.exe" 'stand-in'

$key = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey('Environment', $true)
$read = { $key.GetValue('Path', '', 'DoNotExpandEnvironmentNames') }
$before = & $read
$kind = $key.GetValueKind('Path')
$appdata = $env:LOCALAPPDATA
try {
    $env:LOCALAPPDATA = Join-Path $ctx.Work 'appdata'
    $fragment = "$env:LOCALAPPDATA\Microsoft\Windows Terminal\Fragments\Shuttlecraft\shuttlecraft.json"
    & "$($ctx.Repo)\scripts\install-setup.ps1" -Dest $dest | Out-Null
    if ((& $read) -like "*$dest\cmd*") { 'passed install adds DEST\cmd to the user PATH' } else { 'failed DEST\cmd is not in the user PATH' }
    if (Test-Path $fragment) { 'passed install writes the Terminal profile' } else { 'failed no Terminal profile' }
    & "$($ctx.Repo)\scripts\install-setup.ps1" -Dest $dest -Uninstall | Out-Null
    if ((& $read) -ceq $before) { 'passed uninstall restores the user PATH text' } else { 'failed the user PATH text differs after uninstall' }
    if ($key.GetValueKind('Path') -eq $kind) { "passed the user PATH stays $kind" } else { "failed the user PATH was $kind, now $($key.GetValueKind('Path'))" }
    if (Test-Path $fragment) { 'failed the Terminal profile is left behind' } else { 'passed uninstall removes the Terminal profile' }
} finally {
    $env:LOCALAPPDATA = $appdata
    $key.SetValue('Path', $before, $kind)
    $key.Close()
}

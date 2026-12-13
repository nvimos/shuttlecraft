# trim-tools: HTTPS-style password auth goes through wincred. A local HTTP server with Basic auth
# serves a bare repo; the first clone gets the password from an askpass script, the second only
# from the credential wincred stored. The prompt typed in a terminal is not covered, nor ssh.
param($ctx)
if (-not $ctx.Tree -or -not (Test-Path "$($ctx.Tree)\cmd\git.exe")) { return "skipped no built tree at $($ctx.Tree) (make shuttlecraft)" }
$git = "$($ctx.Tree)\cmd\git.exe"
$w = $ctx.Work
& $git init -q --bare "$w\repo.git"
& $git -C "$w\repo.git" update-server-info

$port = Get-Random -Minimum 20000 -Maximum 40000
$server = Start-ThreadJob -ArgumentList $port, "$w\repo.git" -ScriptBlock {
    param($port, $root)
    $listener = [Net.HttpListener]::new()
    $listener.Prefixes.Add("http://localhost:$port/")
    $listener.Start()
    $want = 'Basic ' + [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes('verify:s3cret'))
    try {
        while ($true) {
            $pending = $listener.GetContextAsync()
            while (-not $pending.Wait(200)) { }
            $c = $pending.Result
            $file = Join-Path $root ($c.Request.Url.AbsolutePath -replace '^/repo\.git/', '')
            if ($c.Request.Headers['Authorization'] -ne $want) {
                $c.Response.StatusCode = 401
                $c.Response.AddHeader('WWW-Authenticate', 'Basic realm="verify"')
            } elseif (Test-Path -LiteralPath $file -PathType Leaf) {
                $bytes = [IO.File]::ReadAllBytes($file)
                $c.Response.OutputStream.Write($bytes, 0, $bytes.Length)
            } else {
                $c.Response.StatusCode = 404
            }
            $c.Response.Close()
        }
    } finally { $listener.Stop() }
}
$url = "http://verify@localhost:$port/repo.git"
Set-Content "$w\askpass.sh" "#!/bin/sh`necho s3cret" -NoNewline
$env:GIT_TERMINAL_PROMPT = '0'
try {
    $env:GIT_ASKPASS = "$w\askpass.sh" -replace '\\', '/'
    & $git clone -q $url "$w\one" 2>&1 | Out-Null
    if ($LASTEXITCODE) { 'failed clone with a password from askpass' } else { 'passed clone with a password' }
    $env:GIT_ASKPASS = $null
    & $git clone -q $url "$w\two" 2>&1 | Out-Null
    if ($LASTEXITCODE) { 'failed second clone: wincred did not give the password back' } else { 'passed second clone uses the password wincred stored' }
} finally {
    "protocol=http`nhost=localhost:$port`nusername=verify`n" | & $git credential reject
    $env:GIT_ASKPASS = $null
    $env:GIT_TERMINAL_PROMPT = $null
    Stop-Job $server; Remove-Job -Force $server
}
'skipped password typed at a terminal prompt, and the ssh passphrase prompt (need a terminal)'

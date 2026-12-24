# installer-hardlinks 5.2: make install twice into the same throwaway DEST, then check it.
param($ctx)
if (-not $ctx.Tree -or -not (Test-Path "$($ctx.Tree)\bin\bash.exe")) { return "skipped no built tree at $($ctx.Tree) (make shuttlecraft)" }
$dest = Join-Path $ctx.Work 'Shuttlecraft'
$out = Split-Path $ctx.Tree
foreach ($i in 1, 2) {
    make -C $ctx.Repo install "D=$dest" "OUT=$out" *> (Join-Path $ctx.Work "install-$i.log")
    if ($LASTEXITCODE) { "failed make install, run $i`: $(Get-Content (Join-Path $ctx.Work "install-$i.log") -Tail 1)"; return }
}
'passed make install twice'
$versions = @(Get-ChildItem $ctx.Work -Directory -Filter 'Shuttlecraft-*')
if ($versions.Count -eq 2) { 'passed both versions are kept' } else { "failed $($versions.Count) version folders, want 2" }
if ((Get-Item $dest).LinkType -eq 'Junction') { 'passed DEST is a junction' } else { 'failed DEST is not a junction' }
$check = & "$dest\bin\bash.exe" -l "$($ctx.Repo)\scripts\check-build.sh" 2>&1
if ($LASTEXITCODE) { "failed check-build of DEST: $((@($check) -match '^\s*failed') -join '; ')" } else { 'passed check-build of DEST' }
# Before the scratch folder is removed: take the junction away, never recurse through it.
[IO.Directory]::Delete($dest)

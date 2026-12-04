# يرفع «شفته» للآيفون على مستودع عامّ مؤقّت (kiraq00009) ويشغّل البناء السحابيّ
Set-Location $PSScriptRoot
$gh = "C:\Program Files\GitHub CLI\gh.exe"
& $gh auth status
if (-not (Test-Path .git)) { git init -q -b main }
git add -A
git -c user.name=kiraq00009 -c user.email=kiraq00009@users.noreply.github.com commit -qm "Seenit iOS 1.0" 2>$null
& $gh repo view kiraq00009/seenit-ios *> $null
if ($LASTEXITCODE -ne 0) { & $gh repo create kiraq00009/seenit-ios --public --source . --push } else { git push -u origin main }
Start-Sleep 15
& $gh run list -R kiraq00009/seenit-ios -L 3

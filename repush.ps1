# دفعة تصحيح: commit + push لنفس المستودع المؤقّت
Set-Location $PSScriptRoot
git add -A
git -c user.name=kiraq00009 -c user.email=kiraq00009@users.noreply.github.com commit -qm "fix build"
git push -q origin main
Start-Sleep 8
& "C:\Program Files\GitHub CLI\gh.exe" run list -R kiraq00009/seenit-ios -L 2

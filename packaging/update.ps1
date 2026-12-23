# On main, fetches the newest version, as bin/play.sh does on Linux. A script PowerShell reads whole,
# so that an update of the batch files that call it does no harm. Never touches local changes or commits.
if ($env:WONDERWERK_UPDATE -eq 'no') { exit 0 }
if (-not (Get-Command git -ErrorAction SilentlyContinue)) { exit 0 }
if ((git symbolic-ref --quiet --short HEAD 2>$null) -ne 'main') { exit 0 }
git rev-parse --quiet --verify '@{upstream}' 2>$null | Out-Null
if ($LASTEXITCODE -ne 0) { exit 0 }
$env:GIT_TERMINAL_PROMPT = '0'
git fetch --quiet 2>$null
if ($LASTEXITCODE -ne 0) { Write-Output 'Could not look for a newer version; playing this one.'; exit 0 }
if ([int](git rev-list --count 'HEAD..@{upstream}') -eq 0) { exit 0 }
git merge --ff-only --quiet '@{upstream}' 2>$null | Out-Null
if ($LASTEXITCODE -eq 0) { Write-Output 'Updated to the newest version.' }
else { Write-Output 'There is a newer version, but local changes are in the way; playing this one.' }

# Puts a Wonderwerk shortcut with the game's icon beside wonderwerk.cmd and in the Start menu, to play this checkout.
$root = Split-Path -Parent $PSScriptRoot
$shell = New-Object -ComObject WScript.Shell
$menu = Join-Path ([Environment]::GetFolderPath('Programs')) 'Wonderwerk (from source).lnk'
foreach ($file in @((Join-Path $root 'Wonderwerk.lnk'), $menu)) {
    $link = $shell.CreateShortcut($file)
    $link.TargetPath = Join-Path $root 'wonderwerk.cmd'
    $link.WorkingDirectory = $root
    $link.IconLocation = Join-Path $root 'packaging\wonderwerk.ico'
    $link.Save()
}
Write-Output "Wonderwerk is in the Start menu now. To take it out again, delete $menu."

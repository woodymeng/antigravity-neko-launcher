. "$PSScriptRoot\common.ps1"
Assert-NekoApp $App
foreach ($link in $Links) {
    if (Test-NekoLink $link) { Remove-Item -LiteralPath $link.Path }
    if (Test-Path -LiteralPath $link.Backup) {
        if (Test-Path -LiteralPath $link.Path) {
            Write-Warning "Kept a newer shortcut. Original backup: $($link.Backup)"
        } else {
            [IO.File]::Move($link.Backup, $link.Path)
        }
    }
}
if (Test-Path -LiteralPath $App) { Remove-Item -LiteralPath $App -Recurse -Force }
$cache = Join-Path $Root 'WebView2'
if (Test-Path -LiteralPath $cache) {
    if (!((Get-Item -LiteralPath $cache -Force).Attributes -band [IO.FileAttributes]::ReparsePoint)) {
        Remove-Item -LiteralPath $cache -Recurse -Force
    }
}
if ((Test-Path -LiteralPath $Root) -and !(Get-ChildItem -LiteralPath $Root -Force)) {
    [IO.Directory]::Delete($Root)
}
Write-Host 'Launcher removed. Existing config.json and official Antigravity files are preserved.'

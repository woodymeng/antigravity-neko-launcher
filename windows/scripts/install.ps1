. "$PSScriptRoot\common.ps1"
$source = Join-Path $PSScriptRoot 'app'
foreach ($file in $ExeName, 'player.js', 'splash\index.html', 'videos\trio.mp4', 'trio.jpg',
                  'icons-win\neon.ico', 'icons-win\carbon.ico', 'icons-win\hydrogen.ico') {
    if (!(Test-Path -LiteralPath (Join-Path $source $file) -PathType Leaf)) {
        throw "Missing $file. Extract the entire Windows release ZIP or run windows\build.ps1."
    }
}
Assert-NekoApp $App
foreach ($link in $Links) {
    if ((Test-Path -LiteralPath $link.Path) -and !(Test-NekoLink $link) -and
        (Test-Path -LiteralPath $link.Backup)) {
        throw "A different shortcut and an original backup both exist. Check $($link.Path) and $($link.Backup)."
    }
}
[IO.Directory]::CreateDirectory($Root) | Out-Null
$stage = Join-Path $Root ([Guid]::NewGuid().ToString())
$old = Join-Path $Root ([Guid]::NewGuid().ToString())
$installed = $false
$created = @()
$backedUp = @()
try {
    Copy-Item -LiteralPath $source -Destination $stage -Recurse
    Set-Content -LiteralPath (Join-Path $stage '.neko-install') -Value 'Antigravity Neko Boot'
    if (Test-Path -LiteralPath $App) { [IO.Directory]::Move($App, $old) }
    [IO.Directory]::Move($stage, $App)
    $installed = $true
    foreach ($link in $Links) {
        if (Test-NekoLink $link) { continue } # Keep the user's mascot on upgrade.
        if (Test-Path -LiteralPath $link.Path) {
            [IO.File]::Move($link.Path, $link.Backup)
            $backedUp += $link
        }
        $created += $link
        Set-NekoIcon $link 'neon'
    }
} catch {
    foreach ($link in $created) {
        if (Test-NekoLink $link) { Remove-Item -LiteralPath $link.Path }
    }
    foreach ($link in $backedUp) { [IO.File]::Move($link.Backup, $link.Path) }
    if ($installed) { [IO.Directory]::Move($App, $stage) }
    if (Test-Path -LiteralPath $old) { [IO.Directory]::Move($old, $App) }
    throw
} finally {
    if (Test-Path -LiteralPath $stage) { Remove-Item -LiteralPath $stage -Recurse -Force }
}
if (Test-Path -LiteralPath $old) { Remove-Item -LiteralPath $old -Recurse -Force }
Write-Host "Installed Antigravity Studio on the desktop and Start menu: $Exe"

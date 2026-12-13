Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$Root = Join-Path $env:LOCALAPPDATA 'AntigravityNekoBoot'
$App = Join-Path $Root 'app'
$ExeName = 'AntigravityNekoLauncher.exe'
$Exe = Join-Path $App $ExeName
$Shell = New-Object -ComObject WScript.Shell
$Links = foreach ($folder in 'DesktopDirectory', 'Programs') {
    $dir = [Environment]::GetFolderPath($folder)
    if (!$dir) { throw "Missing shell folder: $folder" }
    [pscustomobject]@{
        Path = Join-Path $dir 'Antigravity Studio.lnk'
        Backup = Join-Path $Root "$folder.original.lnk"
    }
}

function Test-NekoLink($link) {
    (Test-Path -LiteralPath $link.Path -PathType Leaf) -and
        ($Shell.CreateShortcut($link.Path).TargetPath -eq $Exe)
}

function Assert-NekoApp($dir) {
    if (Test-Path -LiteralPath $dir) {
        if (((Get-Item -LiteralPath $dir -Force).Attributes -band [IO.FileAttributes]::ReparsePoint) -or
            !(Test-Path -LiteralPath (Join-Path $dir '.neko-install') -PathType Leaf)) {
            throw "Refusing to replace an unrelated directory: $dir"
        }
    }
}

function Set-NekoIcon($link, $mascot) {
    $icon = Join-Path $App "icons-win\$mascot.ico"
    if (!(Test-Path -LiteralPath $icon -PathType Leaf)) { throw "Missing $icon" }
    $shortcut = $Shell.CreateShortcut($link.Path)
    $shortcut.TargetPath = $Exe
    $shortcut.WorkingDirectory = $App
    $shortcut.IconLocation = "$icon,0"
    $shortcut.Description = 'Antigravity Neko Boot'
    $shortcut.Save()
    if (!(Test-NekoLink $link)) { throw "Could not save $($link.Path)" }
}

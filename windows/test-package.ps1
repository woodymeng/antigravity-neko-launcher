# Only run on a disposable hosted Windows runner, never on a user's desktop.
param([Parameter(Mandatory)][string]$Archive)
$ErrorActionPreference = 'Stop'
if ($env:GITHUB_ACTIONS -ne 'true' -or $env:NEKO_RUNNER -ne 'github-hosted') {
    throw 'Requires a fresh GitHub-hosted runner.'
}
$package = Join-Path $env:RUNNER_TEMP 'Neko test package'
Expand-Archive -LiteralPath $Archive -DestinationPath $package
. "$package\common.ps1"
if (Test-Path -LiteralPath $Root) { throw 'Unexpected existing install.' }
foreach ($link in $Links) {
    if (Test-Path -LiteralPath $link.Path) { throw "Shortcut already exists: $($link.Path)" }
}
$desktop = $Links[0].Path
$original = $Shell.CreateShortcut($desktop)
$original.TargetPath = "$env:SystemRoot\System32\notepad.exe"
$original.Save()
$hash = (Get-FileHash -LiteralPath $desktop).Hash
& "$package\install.ps1"
foreach ($name in 'neon','carbon','hydrogen') {
    & "$package\switch-mascot.ps1" $name
    foreach ($link in $Links) {
        if (!(Test-NekoLink $link) -or $Shell.CreateShortcut($link.Path).IconLocation -notlike "*$name.ico*") {
            throw "Wrong shortcut for $name"
        }
    }
}
& "$package\install.ps1"
& "$package\uninstall.ps1"
if ((Get-FileHash -LiteralPath $desktop).Hash -ne $hash -or (Test-Path $Links[1].Path) -or (Test-Path $App)) {
    throw 'Uninstall did not restore the initial state.'
}
Remove-Item -LiteralPath $desktop

# Smoke mode uses defaults, never launches Antigravity, and requires actual video playback.
$preview = Start-Process -FilePath "$package\app\$ExeName" -ArgumentList '--smoke-test' -PassThru
if (!$preview.WaitForExit(30000)) { throw 'Preview timeout.' }
if ($preview.ExitCode -ne 0) { throw "Preview failed ($($preview.ExitCode)). Check WebView2 and H.264 support." }

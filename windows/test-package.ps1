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

# Some Windows Server runner images have Edge but no WebView2 runtime.
$runtime = "\Microsoft\EdgeWebView\Application\*\msedgewebview2.exe"
if (!(Test-Path ("${env:ProgramFiles(x86)}" + $runtime)) -and !(Test-Path ($env:LOCALAPPDATA + $runtime))) {
    Write-Host 'Provisioning WebView2 for the disposable runner'
    $installer = Join-Path $env:RUNNER_TEMP 'MicrosoftEdgeWebview2Setup.exe'
    Invoke-WebRequest -UseBasicParsing 'https://go.microsoft.com/fwlink/p/?LinkId=2124703' -OutFile $installer
    $signature = Get-AuthenticodeSignature $installer
    if ($signature.Status -ne 'Valid' -or $signature.SignerCertificate.Subject -notmatch 'CN=Microsoft Corporation,') {
        throw 'WebView2 installer signature verification failed.'
    }
    $setup = Start-Process $installer -ArgumentList '/silent','/install' -Wait -PassThru
    Write-Host "WebView2 setup exit code $($setup.ExitCode)"
}
# Keep the process handle open to retrieve the exit code on Windows PowerShell 5.1.
$start = New-Object System.Diagnostics.ProcessStartInfo
$start.FileName = "$package\app\$ExeName"
$start.Arguments = '--smoke-test'
$start.UseShellExecute = $false
$start.RedirectStandardError = $true
$preview = [Diagnostics.Process]::Start($start)
$errors = $preview.StandardError.ReadToEndAsync()
if (!$preview.WaitForExit(30000)) { throw 'Preview timeout.' }
Write-Host $errors.Result
if ($preview.ExitCode -ne 0) { throw "Preview failed ($($preview.ExitCode)). Check WebView2 and H.264 support." }
Write-Host 'WebView2 preview reached the video handoff.'

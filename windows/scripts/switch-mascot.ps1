param([Parameter(Mandatory, Position=0)][ValidateSet('neon','carbon','hydrogen')][string]$Mascot)
. "$PSScriptRoot\common.ps1"
Assert-NekoApp $App
if (!(Test-Path -LiteralPath $Exe)) { throw 'Run install.bat first.' }
$count = 0
foreach ($link in $Links) {
    if (Test-NekoLink $link) {
        Set-NekoIcon $link $Mascot.ToLowerInvariant()
        $count++
    }
}
if (!$count) { throw 'No launcher shortcuts found.' }
Write-Host "Updated $count shortcut(s) to $Mascot."

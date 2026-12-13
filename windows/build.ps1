param([ValidatePattern('^\d+\.\d+\.\d+$')][string]$Version = '1.0.0')
$ErrorActionPreference = 'Stop'
$repo = Split-Path $PSScriptRoot
$dist = Join-Path $repo 'dist'
$package = Join-Path $dist 'Windows'
$payload = Join-Path $package 'app'
$archive = Join-Path $dist "Antigravity-Neko-Boot-v$Version-Windows.zip"

if (Test-Path -LiteralPath $package) { Remove-Item -LiteralPath $package -Recurse -Force }
dotnet publish "$PSScriptRoot/AntigravityNekoLauncher.csproj" -c Release -r win-x64 --self-contained true "-p:Version=$Version" -o $payload
if ($LASTEXITCODE) { throw 'Windows publish failed.' }
Get-ChildItem -LiteralPath "$PSScriptRoot/scripts" -File | Copy-Item -Destination $package
Copy-Item -LiteralPath "$repo/LICENSE" -Destination $package
Add-Type -AssemblyName System.IO.Compression.FileSystem
if (Test-Path -LiteralPath $archive) { Remove-Item -LiteralPath $archive }
[IO.Compression.ZipFile]::CreateFromDirectory($package, $archive)
Write-Host "Built $archive"

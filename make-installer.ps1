$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$package = Join-Path $PSScriptRoot 'package-fullruntime'
$publish = Join-Path $root 'bin\Release\net11.0-windows\win-x64\publish'
$setup = Join-Path $root 'BubbleScratch-Setup.exe'
$sed = Join-Path $PSScriptRoot 'BubbleScratch-Setup.sed'
if (!(Test-Path -LiteralPath $publish)) { throw "Publish output not found at $publish. Run dotnet publish first." }
New-Item -ItemType Directory -Path $package -Force | Out-Null
Get-ChildItem -LiteralPath $publish -File | Where-Object { $_.Extension -ne '.pdb' } | Copy-Item -Destination $package -Force
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'install.cmd'), (Join-Path $PSScriptRoot 'install.ps1'), (Join-Path $PSScriptRoot 'uninstall.ps1') -Destination $package -Force
$files = Get-ChildItem -LiteralPath $package -File | Sort-Object Name
$lines = [System.Collections.Generic.List[string]]::new()
$lines.Add('[Version]')
$lines.Add('Class=IEXPRESS')
$lines.Add('SEDVersion=3')
$lines.Add('[Options]')
$lines.Add('PackagePurpose=InstallApp')
$lines.Add('ShowInstallProgramWindow=0')
$lines.Add('HideExtractAnimation=1')
$lines.Add('UseLongFileName=1')
$lines.Add('InsideCompressed=1')
$lines.Add('CAB_FixedSize=0')
$lines.Add('CAB_ResvCodeSigning=0')
$lines.Add('RebootMode=N')
$lines.Add('InstallPrompt=')
$lines.Add('DisplayLicense=')
$lines.Add('FinishMessage=Bubble Scratch Studio is installed.')
$lines.Add("TargetName=$setup")
$lines.Add('FriendlyName=Bubble Scratch Studio Setup')
$lines.Add('AppLaunched=cmd.exe /c install.cmd')
$lines.Add('PostInstallCmd=<None>')
$lines.Add('AdminQuietInstCmd=')
$lines.Add('UserQuietInstCmd=')
$lines.Add('SourceFiles=SourceFiles')
$lines.Add('[SourceFiles]')
$lines.Add("SourceFiles0=$package")
$lines.Add('[SourceFiles0]')
for ($i = 0; $i -lt $files.Count; $i++) { $lines.Add("%FILE$i%=") }
$lines.Add('[Strings]')
for ($i = 0; $i -lt $files.Count; $i++) { $lines.Add("FILE$i=`"$($files[$i].Name)`"") }
[System.IO.File]::WriteAllLines($sed, $lines, [System.Text.Encoding]::ASCII)
Start-Process -FilePath "$env:WINDIR\System32\iexpress.exe" -ArgumentList @('/N', '/Q', $sed) -Wait
if (!(Test-Path -LiteralPath $setup)) { throw "IExpress did not create the installer at $setup" }
Get-Item -LiteralPath $setup | Select-Object FullName, Length

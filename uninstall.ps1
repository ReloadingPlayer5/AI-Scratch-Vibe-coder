$ErrorActionPreference = 'SilentlyContinue'
$installDir = Join-Path $env:LOCALAPPDATA 'Programs\Bubble Scratch Studio'
$desktopLink = Join-Path ([Environment]::GetFolderPath('Desktop')) 'Bubble Scratch Studio.lnk'
Remove-Item -LiteralPath $desktopLink -Force
Remove-Item -LiteralPath 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\BubbleScratchStudio' -Recurse -Force
Remove-Item -LiteralPath $installDir -Recurse -Force

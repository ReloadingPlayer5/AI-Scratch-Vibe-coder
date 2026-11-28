$ErrorActionPreference = 'Stop'
$installDir = Join-Path $env:LOCALAPPDATA 'Programs\Bubble Scratch Studio'
New-Item -ItemType Directory -Path $installDir -Force | Out-Null
Get-ChildItem -LiteralPath $PSScriptRoot -File | Where-Object { $_.Name -notin @('install.cmd', 'install.ps1', 'uninstall.ps1') } | Copy-Item -Destination $installDir -Force
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'uninstall.ps1') -Destination (Join-Path $installDir 'uninstall.ps1') -Force
$shell = New-Object -ComObject WScript.Shell
$desktop = [Environment]::GetFolderPath('Desktop')
if (!(Test-Path -LiteralPath $desktop)) { New-Item -ItemType Directory -Path $desktop -Force | Out-Null }
$shortcut = $shell.CreateShortcut((Join-Path $desktop 'Bubble Scratch Studio.lnk'))
$shortcut.TargetPath = Join-Path $installDir 'BubbleScratch.exe'
$shortcut.WorkingDirectory = $installDir
$shortcut.Description = 'Create AI-assisted Scratch games'
$shortcut.Save()
$key = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\BubbleScratchStudio'
New-Item -Path $key -Force | Out-Null
Set-ItemProperty -Path $key -Name DisplayName -Value 'Bubble Scratch Studio'
Set-ItemProperty -Path $key -Name DisplayVersion -Value '1.0.0'
Set-ItemProperty -Path $key -Name Publisher -Value 'Bubble Scratch Studio'
Set-ItemProperty -Path $key -Name DisplayIcon -Value (Join-Path $installDir 'BubbleScratch.exe')
Set-ItemProperty -Path $key -Name UninstallString -Value "powershell.exe -NoProfile -ExecutionPolicy Bypass -File `"$(Join-Path $installDir 'uninstall.ps1')`""
Start-Process (Join-Path $installDir 'BubbleScratch.exe')

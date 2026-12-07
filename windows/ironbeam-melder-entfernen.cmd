@echo off
rem Entfernt den Ironbeam-Melder wieder (Autostart und Programmdatei).
del /Q "%APPDATA%\Microsoft\Windows\Start Menu\Programs\Startup\ironbeam-melder.vbs" 2>nul
powershell -NoProfile -Command "Get-CimInstance Win32_Process -Filter \"Name='powershell.exe'\" | Where-Object { $_.CommandLine -like '*ironbeam-melder.ps1*' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }"
rmdir /S /Q "%LOCALAPPDATA%\IronbeamMelder" 2>nul
echo Ironbeam-Melder entfernt.
pause

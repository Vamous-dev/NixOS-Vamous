@echo off
rem Entfernt den Trade-Aufnahme-Empfaenger wieder (Autostart und Programmdatei).
rem OBS, die OBS-Szene "Trade-Aufnahme" und deine Videos bleiben.
del /Q "%APPDATA%\Microsoft\Windows\Start Menu\Programs\Startup\trade-aufnahme.vbs" 2>nul
powershell -NoProfile -Command "Get-CimInstance Win32_Process -Filter \"Name='powershell.exe'\" | Where-Object { $_.CommandLine -like '*trade-aufnahme-empfaenger.ps1*' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }"
rmdir /S /Q "%LOCALAPPDATA%\TradeAufnahme" 2>nul
echo Trade-Aufnahme-Empfaenger entfernt. Der Trading-PC nimmt ab jetzt wieder selbst auf.
pause

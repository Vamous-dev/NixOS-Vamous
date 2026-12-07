@echo off
rem Richtet den Ironbeam-Melder ein: startet ab jetzt bei jeder Windows-Anmeldung
rem unsichtbar im Hintergrund. Einmal doppelklicken. Keine Admin-Rechte noetig.
rem Entfernen: ironbeam-melder-entfernen.cmd doppelklicken.
set "ZIEL=%LOCALAPPDATA%\IronbeamMelder"
set "AUTOSTART=%APPDATA%\Microsoft\Windows\Start Menu\Programs\Startup"
if not exist "%ZIEL%" mkdir "%ZIEL%"
copy /Y "%~dp0ironbeam-melder.ps1" "%ZIEL%\ironbeam-melder.ps1" >nul || goto fehler
> "%AUTOSTART%\ironbeam-melder.vbs" echo CreateObject("WScript.Shell").Run "powershell -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File ""%ZIEL%\ironbeam-melder.ps1""", 0, False
wscript "%AUTOSTART%\ironbeam-melder.vbs"
echo.
echo Fertig: Der Ironbeam-Melder laeuft jetzt und startet bei jeder Anmeldung mit.
echo Der NixOS-PC meldet sich, sobald Ironbeam hier geoeffnet wird.
echo.
pause
exit /b 0
:fehler
echo Fehler: ironbeam-melder.ps1 muss im selben Ordner liegen wie diese Datei.
pause
exit /b 1

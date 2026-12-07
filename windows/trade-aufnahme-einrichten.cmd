@echo off
rem Richtet die Trade-Aufnahme auf diesem Backup-PC ein: OBS nimmt das Bild der Elgato auf,
rem solange am Trading-PC (NixOS) in Sierra Chart ein Trade offen ist.
rem Einmal doppelklicken. Entfernen: trade-aufnahme-entfernen.cmd doppelklicken.
setlocal
set "ZIEL=%LOCALAPPDATA%\TradeAufnahme"
set "AUTOSTART=%APPDATA%\Microsoft\Windows\Start Menu\Programs\Startup"
if not exist "%~dp0trade-aufnahme-empfaenger.ps1" goto fehler

echo.
echo  Trade-Aufnahme auf dem Backup-PC einrichten
echo  ============================================
echo.

rem 1. OBS Studio (nimmt auf). Fehlt es, wird es mit winget installiert.
set "OBS="
if exist "%ProgramFiles%\obs-studio\bin\64bit\obs64.exe" set "OBS=ja"
if not defined OBS (
  echo  [1/4] OBS Studio wird installiert ...
  winget install --id OBSProject.OBSStudio -e --accept-source-agreements --accept-package-agreements
  if not exist "%ProgramFiles%\obs-studio\bin\64bit\obs64.exe" (
    echo.
    echo  OBS liess sich nicht automatisch installieren. Die Download-Seite oeffnet sich:
    echo  OBS installieren und diese Datei danach nochmal doppelklicken.
    start "" "https://obsproject.com/download"
    pause
    exit /b 1
  )
) else (
  echo  [1/4] OBS Studio ist schon da.
)

rem 2. Frisch installiertes OBS einmal oeffnen, damit es sein Profil anlegt
if not exist "%APPDATA%\obs-studio\basic\profiles" (
  echo.
  echo  [2/4] OBS oeffnet sich jetzt zum ersten Mal. Fragt es nach dem Assistenten:
  echo        Abbrechen. Dann OBS mit dem X oben rechts schliessen.
  start "" /D "%ProgramFiles%\obs-studio\bin\64bit" "%ProgramFiles%\obs-studio\bin\64bit\obs64.exe"
  timeout /t 10 /nobreak >nul
)

rem    OBS muss einmal zu sein, damit Fernsteuerung und Vorlauf eingeschaltet werden koennen
:obs_offen
tasklist /FI "IMAGENAME eq obs64.exe" | find /I "obs64.exe" >nul
if not errorlevel 1 (
  echo.
  echo  [2/4] Bitte OBS jetzt ganz schliessen, auch unten rechts im Infobereich,
  echo        dann hier eine Taste druecken.
  pause >nul
  goto obs_offen
)
echo  [2/4] OBS ist geschlossen.

rem 3. Windows-Firewall: Start/Stopp vom Trading-PC durchlassen (nur aus dem Heimnetz)
echo  [3/4] Firewall: Windows fragt gleich nach Admin-Rechten, bitte mit Ja bestaetigen.
powershell -NoProfile -Command "Start-Process cmd -Verb RunAs -Wait -WindowStyle Hidden -ArgumentList '/c netsh advfirewall firewall delete rule name=Trade-Aufnahme-Heimnetz >nul & netsh advfirewall firewall add rule name=Trade-Aufnahme-Heimnetz dir=in action=allow protocol=UDP localport=47812 remoteip=localsubnet profile=any'"

rem 4. Empfaenger kopieren, in den Autostart legen und starten
if not exist "%ZIEL%" mkdir "%ZIEL%"
powershell -NoProfile -Command "Get-CimInstance Win32_Process -Filter \"Name='powershell.exe'\" | Where-Object { $_.CommandLine -like '*trade-aufnahme-empfaenger.ps1*' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }"
copy /Y "%~dp0trade-aufnahme-empfaenger.ps1" "%ZIEL%\trade-aufnahme-empfaenger.ps1" >nul || goto fehler
> "%AUTOSTART%\trade-aufnahme.vbs" echo CreateObject("WScript.Shell").Run "powershell -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File ""%ZIEL%\trade-aufnahme-empfaenger.ps1""", 0, False
wscript "%AUTOSTART%\trade-aufnahme.vbs"
echo  [4/4] Empfaenger laeuft und startet ab jetzt bei jeder Anmeldung mit.
echo.
echo  Fertig. In ein paar Sekunden startet OBS unten rechts im Infobereich.
echo   - Fragt OBS nach dem "Assistenten fuer die automatische Konfiguration": Abbrechen.
echo   - Das Elgato-Programm (Elgato Studio / 4K Capture Utility) bitte SCHLIESSEN:
echo     die Elgato kann nur von einem Programm gleichzeitig benutzt werden.
echo     Das Bild des Trading-PCs siehst du stattdessen in OBS (Szene "Trade-Aufnahme").
echo   - Am Trading-PC kommt die Meldung "Backup-PC bereit".
echo.
echo  Videos: Videos\Trades     Protokoll: %ZIEL%\protokoll.txt
echo.
pause
exit /b 0

:fehler
echo Fehler: trade-aufnahme-empfaenger.ps1 muss im selben Ordner liegen wie diese Datei.
pause
exit /b 1

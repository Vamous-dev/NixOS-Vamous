# Trade-Aufnahme-Empfänger für den Backup-PC (Windows)
# Der Trading-PC (NixOS) ruft jede Sekunde ins Heimnetz (UDP, Port 47812), ob in Sierra Chart
# ein Trade offen ist und wie das Video heißen soll. Dieses Skript hört mit und lässt OBS das
# Bild der Elgato aufnehmen, solange der Trade offen ist. Es meldet dem Trading-PC zurück, ob es
# bereit ist und aufnimmt (sofort nach Start/Stopp, sonst alle 10 s, beim Aufnehmen alle 2 s).
# Ist es das nicht, nimmt der Trading-PC selbst auf.
# Vorlauf (Schalter tradeAufnahmeVorlauf am Trading-PC): nur wenn an, hält OBS die letzten
# 30 Sekunden im Speicher und speichert sie beim Einstieg. Aus = bis zum Einstieg läuft nichts. Videos: Videos\Trades\7.12.26_09.15_Trade-1.mp4 (Windows erlaubt kein ":").
# OBS wird über seine eingebaute Fernsteuerung (obs-websocket, nur auf diesem PC) gesteuert.
# Einrichten: trade-aufnahme-einrichten.cmd doppelklicken (einmalig).
# Protokoll: %LOCALAPPDATA%\TradeAufnahme\protokoll.txt
$ErrorActionPreference = 'Stop'
$Port = 47812
$PC = [Environment]::MachineName
$Szene = 'Trade-Aufnahme'
$Quelle = 'Elgato (Trade-Aufnahme)'
$KartenMuster = 'elgato|4k s|game capture|cam link'
$Vorlauf = 30      # Länge des Vorlaufs in Sekunden (an/aus schaltet der Trading-PC)
$Script:VorlaufGewuenscht = $false
$StilleMax = 600   # Sekunden ohne Nachricht vom Trading-PC: Aufnahme sicherheitshalber beenden
$Videos = [Environment]::GetFolderPath('MyVideos')
if (-not $Videos) { $Videos = Join-Path $HOME 'Videos' }
$Ordner = Join-Path $Videos 'Trades'
$Daten = Join-Path $env:LOCALAPPDATA 'TradeAufnahme'
$Protokoll = Join-Path $Daten 'protokoll.txt'
$ObsKonfig = Join-Path $env:APPDATA 'obs-studio\plugin_config\obs-websocket\config.json'
New-Item -ItemType Directory -Force -Path $Ordner, $Daten | Out-Null

function Log($Text) {
    $Zeile = (Get-Date -Format 'dd.MM. HH:mm:ss') + ' ' + $Text
    try {
        if ((Test-Path $Protokoll) -and (Get-Item $Protokoll).Length -gt 2MB) { Move-Item -Force $Protokoll "$Protokoll.alt" }
        Add-Content -Path $Protokoll -Value $Zeile -Encoding UTF8
    } catch { }
}

# ── OBS finden, Fernsteuerung einschalten, starten ─────────────────────────────
function Obs-Ordner {
    foreach ($Schluessel in 'HKLM:\SOFTWARE\OBS Studio', 'HKLM:\SOFTWARE\WOW6432Node\OBS Studio') {
        try { $p = (Get-ItemProperty $Schluessel -ErrorAction Stop).'(default)'; if ($p -and (Test-Path "$p\bin\64bit\obs64.exe")) { return $p } } catch { }
    }
    $p = Join-Path $env:ProgramFiles 'obs-studio'
    if (Test-Path "$p\bin\64bit\obs64.exe") { return $p }
    return $null
}

function Obs-Laeuft { return [bool](Get-Process -Name obs64 -ErrorAction SilentlyContinue) }

function Obs-Zugang {
    # Fernsteuerung an, mit Passwort, Port 4455. Geht nur, solange OBS geschlossen ist
    # (OBS schreibt die Datei beim Beenden zurück).
    $k = $null
    if (Test-Path $ObsKonfig) { try { $k = Get-Content -Raw -Path $ObsKonfig | ConvertFrom-Json } catch { $k = $null } }
    $Passwort = ''; $ObsPort = 4455; $Aendern = $true
    if ($k) {
        if ($k.server_password) { $Passwort = [string]$k.server_password }
        if ($k.server_port) { $ObsPort = [int]$k.server_port }
        $Aendern = -not ($k.server_enabled -and $k.auth_required -and $Passwort)
    }
    if (-not $Passwort) {
        $Zeichen = [char[]]'abcdefghijkmnpqrstuvwxyzABCDEFGHJKLMNPQRSTUVWXYZ23456789'
        $Passwort = -join (1..20 | ForEach-Object { $Zeichen | Get-Random })
    }
    if ($Aendern -and -not (Obs-Laeuft)) {
        New-Item -ItemType Directory -Force -Path (Split-Path $ObsKonfig) | Out-Null
        $Neu = [ordered]@{ alerts_enabled = $false; auth_required = $true; first_load = $false
                           server_enabled = $true; server_password = $Passwort; server_port = $ObsPort }
        [IO.File]::WriteAllText($ObsKonfig, ($Neu | ConvertTo-Json), (New-Object Text.UTF8Encoding $false))
        Log 'OBS-Fernsteuerung eingeschaltet'
    }
    return @{ Passwort = $Passwort; Port = $ObsPort }
}

function Ini-Setzen($Datei, $Abschnitt, $Werte) {
    $Zeilen = New-Object Collections.Generic.List[string]
    if (Test-Path $Datei) { $Zeilen.AddRange([string[]](Get-Content -Path $Datei -Encoding UTF8)) }
    foreach ($Schluessel in $Werte.Keys) {
        $Neu = "$Schluessel=$($Werte[$Schluessel])"
        $Start = $Zeilen.IndexOf("[$Abschnitt]")
        if ($Start -lt 0) { $Zeilen.Add(''); $Zeilen.Add("[$Abschnitt]"); $Zeilen.Add($Neu); continue }
        $Ende = $Zeilen.Count
        for ($i = $Start + 1; $i -lt $Zeilen.Count; $i++) { if ($Zeilen[$i].StartsWith('[')) { $Ende = $i; break } }
        $Gefunden = $false
        for ($i = $Start + 1; $i -lt $Ende; $i++) { if ($Zeilen[$i].StartsWith("$Schluessel=")) { $Zeilen[$i] = $Neu; $Gefunden = $true } }
        if (-not $Gefunden) { $Zeilen.Insert($Start + 1, $Neu) }
    }
    [IO.File]::WriteAllLines($Datei, $Zeilen, (New-Object Text.UTF8Encoding $false))
}

function Obs-Vorlauf-Einschalten {
    # Wiederholungspuffer in allen OBS-Profilen an: OBS hält immer die letzten $Vorlauf Sekunden
    # im Speicher. Geht nur, solange OBS geschlossen ist.
    if ($Vorlauf -le 0 -or (Obs-Laeuft)) { return }
    foreach ($Ini in Get-ChildItem -Path (Join-Path $env:APPDATA 'obs-studio\basic\profiles\*\basic.ini') -ErrorAction SilentlyContinue) {
        try {
            Ini-Setzen $Ini.FullName 'SimpleOutput' @{ RecRB = 'true'; RecRBTime = $Vorlauf }
            Ini-Setzen $Ini.FullName 'AdvOut' @{ RecRB = 'true'; RecRBTime = $Vorlauf }
        } catch { Log "Vorlauf nicht einstellbar: $($_.Exception.Message)" }
    }
}

$Script:ObsGestartet = [datetime]::MinValue
function Obs-Starten($Zugang) {
    if ((Obs-Laeuft) -or ((Get-Date) - $Script:ObsGestartet).TotalSeconds -lt 60) { return }
    $o = Obs-Ordner
    if (-not $o) { throw 'OBS ist nicht installiert (trade-aufnahme-einrichten.cmd nochmal starten)' }
    $Script:ObsGestartet = Get-Date
    Obs-Vorlauf-Einschalten
    Log 'Starte OBS (unten rechts im Infobereich)'
    Start-Process -FilePath "$o\bin\64bit\obs64.exe" -WorkingDirectory "$o\bin\64bit" -ArgumentList @(
        '--minimize-to-tray', '--disable-shutdown-check', '--disable-missing-files-check',
        '--websocket_port', $Zugang.Port, '--websocket_password', $Zugang.Passwort)
}

# ── obs-websocket (Version 5) ──────────────────────────────────────────────────
$Script:Ws = $null
$Script:Nr = 0

function Ws-Senden($Objekt) {
    $Bytes = [Text.Encoding]::UTF8.GetBytes(($Objekt | ConvertTo-Json -Depth 10 -Compress))
    $Seg = New-Object 'ArraySegment[byte]' (, $Bytes)
    if (-not $Script:Ws.SendAsync($Seg, [Net.WebSockets.WebSocketMessageType]::Text, $true, [Threading.CancellationToken]::None).Wait(5000)) { throw 'OBS antwortet nicht' }
}

function Ws-Empfangen {
    $Puffer = New-Object byte[] 65536
    $Text = New-Object IO.MemoryStream
    do {
        $Seg = New-Object 'ArraySegment[byte]' (, $Puffer)
        $Aufgabe = $Script:Ws.ReceiveAsync($Seg, [Threading.CancellationToken]::None)
        if (-not $Aufgabe.Wait(10000)) { throw 'OBS antwortet nicht' }
        if ($Aufgabe.Result.MessageType -eq [Net.WebSockets.WebSocketMessageType]::Close) { throw 'OBS hat die Verbindung getrennt' }
        $Text.Write($Puffer, 0, $Aufgabe.Result.Count)
    } while (-not $Aufgabe.Result.EndOfMessage)
    return [Text.Encoding]::UTF8.GetString($Text.ToArray()) | ConvertFrom-Json
}

function Sha256Base64($Text) {
    $Sha = [Security.Cryptography.SHA256]::Create()
    return [Convert]::ToBase64String($Sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($Text)))
}

function Obs-Verbinden($Zugang) {
    if ($Script:Ws -and $Script:Ws.State -eq [Net.WebSockets.WebSocketState]::Open) { return }
    $Script:Ws = New-Object Net.WebSockets.ClientWebSocket
    try {
        if (-not $Script:Ws.ConnectAsync([Uri]"ws://127.0.0.1:$($Zugang.Port)", [Threading.CancellationToken]::None).Wait(5000)) { throw 'zeitüberschreitung' }
    } catch {
        $Script:Ws = $null
        throw 'OBS-Fernsteuerung nicht erreichbar'
    }
    $Hallo = Ws-Empfangen
    $Kennung = @{ rpcVersion = 1; eventSubscriptions = 0 }
    if ($Hallo.d.authentication) {
        $Geheim = Sha256Base64 ($Zugang.Passwort + $Hallo.d.authentication.salt)
        $Kennung.authentication = Sha256Base64 ($Geheim + $Hallo.d.authentication.challenge)
    }
    Ws-Senden @{ op = 1; d = $Kennung }
    try { $Antwort = Ws-Empfangen } catch { $Antwort = $null }
    if (-not $Antwort -or $Antwort.op -ne 2) {
        $Script:Ws = $null
        throw 'OBS lehnt das Passwort ab (OBS einmal ganz schließen, es startet dann richtig neu)'
    }
    Log 'Mit OBS verbunden'
}

function Obs($Typ, $DatenObjekt = @{}) {
    $Script:Nr++
    $Id = [string]$Script:Nr
    try {
        Ws-Senden @{ op = 6; d = @{ requestType = $Typ; requestId = $Id; requestData = $DatenObjekt } }
        do { $a = Ws-Empfangen } while ($a.op -ne 7 -or $a.d.requestId -ne $Id)
    } catch {
        $Script:Ws = $null
        throw
    }
    if (-not $a.d.requestStatus.result) { throw "OBS: $Typ ging nicht ($($a.d.requestStatus.comment))" }
    return $a.d.responseData
}

# ── Szene mit der Elgato einrichten (einmalig, prüft sich bei jedem Start) ───────
$Script:SzeneOk = $false
function Szene-Einrichten {
    $Szenen = @((Obs 'GetSceneList').scenes | ForEach-Object { $_.sceneName })
    if ($Szenen -notcontains $Szene) { [void](Obs 'CreateScene' @{ sceneName = $Szene }) }
    $Alle = @((Obs 'GetInputList').inputs)
    # Ton im Video: nur der Ton, der über die Elgato vom Trading-PC kommt. Mikrofon und
    # PC-Ton DIESES PCs stumm schalten, damit sie nicht mit ins Video geraten.
    foreach ($Eingang in $Alle | Where-Object { $_.inputKind -in 'wasapi_input_capture', 'wasapi_output_capture', 'wasapi_process_output_capture' }) {
        try { [void](Obs 'SetInputMute' @{ inputName = $Eingang.inputName; inputMuted = $true }); Log "Stumm im Video: $($Eingang.inputName)" } catch { }
    }
    $Quellen = @($Alle | ForEach-Object { $_.inputName })
    if ($Quellen -notcontains $Quelle) {
        [void](Obs 'CreateInput' @{ sceneName = $Szene; inputName = $Quelle; inputKind = 'dshow_input'
                                    inputSettings = @{ deactivate_when_not_showing = $false }; sceneItemEnabled = $true })
        Start-Sleep -Seconds 1
    }
    $Liste = @((Obs 'GetInputPropertiesListPropertyItems' @{ inputName = $Quelle; propertyName = 'video_device_id' }).propertyItems)
    $Karte = $Liste | Where-Object { $_.itemName -match $KartenMuster } | Select-Object -First 1
    if (-not $Karte) { throw 'Elgato nicht gefunden (USB-Kabel am Backup-PC?)' }
    $Jetzt = (Obs 'GetInputSettings' @{ inputName = $Quelle }).inputSettings
    if ($Jetzt.video_device_id -ne $Karte.itemValue) {
        [void](Obs 'SetInputSettings' @{ inputName = $Quelle; inputSettings = @{ video_device_id = $Karte.itemValue; deactivate_when_not_showing = $false } })
        Log "Elgato gewählt: $($Karte.itemName)"
        Start-Sleep -Seconds 2
        # Beste Auflösung des Trading-PCs, falls die Karte sie anbietet
        try {
            $Aufl = @((Obs 'GetInputPropertiesListPropertyItems' @{ inputName = $Quelle; propertyName = 'resolution' }).propertyItems |
                ForEach-Object { $_.itemValue })
            foreach ($Wunsch in '2560x1440', '1920x1080') {
                if ($Aufl -contains $Wunsch) {
                    [void](Obs 'SetInputSettings' @{ inputName = $Quelle; inputSettings = @{ res_type = 1; resolution = $Wunsch } })
                    Log "Auflösung $Wunsch"
                    break
                }
            }
        } catch { }
        # Bild auf die ganze Aufnahme-Fläche ziehen
        try {
            $Bild = Obs 'GetVideoSettings'
            $Eintrag = (Obs 'GetSceneItemId' @{ sceneName = $Szene; sourceName = $Quelle }).sceneItemId
            [void](Obs 'SetSceneItemTransform' @{ sceneName = $Szene; sceneItemId = $Eintrag; sceneItemTransform = @{
                positionX = 0; positionY = 0; boundsType = 'OBS_BOUNDS_SCALE_INNER'; boundsAlignment = 0
                boundsWidth = [double]$Bild.baseWidth; boundsHeight = [double]$Bild.baseHeight } })
        } catch { }
    }
    $Script:SzeneOk = $true
}

function Hat-Bild {
    try {
        $Eintrag = (Obs 'GetSceneItemId' @{ sceneName = $Szene; sourceName = $Quelle }).sceneItemId
        $t = (Obs 'GetSceneItemTransform' @{ sceneName = $Szene; sceneItemId = $Eintrag }).sceneItemTransform
        return ([double]$t.sourceWidth -gt 0)
    } catch { return $false }
}

# ── Aufnahme ───────────────────────────────────────────────────────────────────
$Script:Name = ''
$Script:VorlaufGespeichert = $false
function Vorlauf-Laeuft {
    try { return [bool](Obs 'GetReplayBufferStatus').outputActive } catch { return $false }
}

function Aufnahme-Starten($Name) {
    if ((Obs 'GetRecordStatus').outputActive) { [void](Obs 'StopRecord'); Start-Sleep -Seconds 2 }
    try { [void](Obs 'SetCurrentProgramScene' @{ sceneName = $Szene }) } catch { }
    # Erst die letzten Sekunden VOR dem Einstieg sichern (eigene Datei ..._Vorlauf), dann aufnehmen
    $Script:VorlaufGespeichert = $false
    if ($Script:VorlaufGewuenscht -and (Vorlauf-Laeuft)) {
        try { [void](Obs 'SaveReplayBuffer'); $Script:VorlaufGespeichert = $true } catch { Log "Vorlauf: $($_.Exception.Message)" }
    }
    [void](Obs 'StartRecord')
    Start-Sleep -Seconds 2
    if (-not (Obs 'GetRecordStatus').outputActive) { throw 'OBS startet die Aufnahme nicht' }
    $Script:Name = $Name
    Log "Aufnahme läuft: $Name"
}

function Verschieben($Pfad, $Stamm) {
    $Endung = [IO.Path]::GetExtension($Pfad)
    for ($i = 1; $i -lt 100; $i++) {
        $Ziel = Join-Path $Ordner ($(if ($i -eq 1) { $Stamm } else { "$Stamm-$i" }) + $Endung)
        if (-not (Test-Path $Ziel)) { break }
    }
    for ($Versuch = 0; $Versuch -lt 30; $Versuch++) {   # OBS schreibt die Datei noch zu Ende
        try { Move-Item -Path $Pfad -Destination $Ziel -ErrorAction Stop; Log "Gespeichert: $Ziel"; return } catch { Start-Sleep -Seconds 1 }
    }
    Log "Konnte nicht umbenennen, Video liegt hier: $Pfad"
}

function Aufnahme-Stoppen {
    $Name = $Script:Name
    $Script:Name = ''
    $Pfad = $null
    try { $Pfad = (Obs 'StopRecord').outputPath } catch { Log "Stopp: $($_.Exception.Message)" }
    $Stamm = ($Name -replace '[:\\/*?"<>|]', '.')
    if ($Script:VorlaufGespeichert) {
        $Script:VorlaufGespeichert = $false
        try {
            $Vor = (Obs 'GetLastReplayBufferReplay').savedReplayPath
            if ($Vor -and (Test-Path $Vor)) { Verschieben $Vor "$($Stamm)_Vorlauf" }
        } catch { Log "Vorlauf: $($_.Exception.Message)" }
    }
    if ($Pfad) { Verschieben $Pfad $Stamm }
}

# ── Heimnetz ───────────────────────────────────────────────────────────────────
$Udp = New-Object Net.Sockets.UdpClient
$Udp.Client.SetSocketOption([Net.Sockets.SocketOptionLevel]::Socket, [Net.Sockets.SocketOptionName]::ReuseAddress, $true)
$Udp.Client.Bind((New-Object Net.IPEndPoint ([Net.IPAddress]::Any), $Port))
$Udp.EnableBroadcast = $true
$Rundruf = New-Object Net.IPEndPoint ([Net.IPAddress]::Broadcast), $Port
$TradingPc = $null      # Adresse des Trading-PCs (aus seiner letzten Nachricht)

Log 'Trade-Aufnahme-Empfänger gestartet'
$Fehler = ''
$LetzteNachricht = [datetime]::MinValue
$Gesendet = [datetime]::MinValue
$Fehlgeschlagen = ''
$Zugang = $null

while ($true) {
    # 1. Nachrichten des Trading-PCs
    while ($Udp.Available -gt 0) {
        $Von = New-Object Net.IPEndPoint ([Net.IPAddress]::Any), 0
        try { $m = [Text.Encoding]::UTF8.GetString($Udp.Receive([ref]$Von)) | ConvertFrom-Json } catch { continue }
        if ($m.app -ne 'trade-aufnahme') { continue }
        $TradingPc = New-Object Net.IPEndPoint $Von.Address, $Port
        $LetzteNachricht = Get-Date
        $Script:VorlaufGewuenscht = [bool]$m.vorlauf
        $TradeName = [string]$m.name
        if ($TradeName.Length -gt 80) { $TradeName = $TradeName.Substring(0, 80) }
        try {
            if ($m.offen -and $TradeName) {
                if ($Script:Name -and $Script:Name -ne $TradeName) { Aufnahme-Stoppen }
                if (-not $Script:Name -and $TradeName -ne $Fehlgeschlagen) {
                    try {
                        if (-not $Zugang) { $Zugang = Obs-Zugang }
                        Obs-Verbinden $Zugang
                        if (-not $Script:SzeneOk) { Szene-Einrichten }
                        Aufnahme-Starten $TradeName
                        $Fehler = ''; $Gesendet = [datetime]::MinValue
                    } catch {
                        $Fehler = $_.Exception.Message; $Fehlgeschlagen = $TradeName
                        Log "Problem beim Start: $Fehler"
                    }
                }
            } elseif (-not $m.offen) {
                if ($Script:Name) { Aufnahme-Stoppen; $Gesendet = [datetime]::MinValue }
                $Fehlgeschlagen = ''
            }
        } catch { Log "Problem: $($_.Exception.Message)" }
    }

    # 2. Sicherheitsnetz: Trading-PC schweigt zu lange
    if ($Script:Name -and ((Get-Date) - $LetzteNachricht).TotalSeconds -gt $StilleMax) {
        Log 'Trading-PC meldet sich nicht mehr: Aufnahme beendet'
        try { Aufnahme-Stoppen } catch { $Script:Name = '' }
    }

    # 3. Bereit? und Rückmeldung an den Trading-PC (beim Aufnehmen alle 2 s, sonst alle 10 s)
    $Abstand = 10; if ($Script:Name) { $Abstand = 2 }
    if (((Get-Date) - $Gesendet).TotalSeconds -ge $Abstand) {
        $Gesendet = Get-Date
        $Bereit = $false
        $VorlaufAn = $false
        try {
            if (-not $Zugang) { $Zugang = Obs-Zugang }
            if (-not (Obs-Laeuft)) { $Script:Ws = $null; $Script:SzeneOk = $false; Obs-Starten $Zugang; throw 'OBS startet gerade' }
            Obs-Verbinden $Zugang
            if (-not $Script:SzeneOk) { Szene-Einrichten }
            if ($Script:Name -and -not (Obs 'GetRecordStatus').outputActive) {
                $Script:Name = ''; throw 'OBS hat die Aufnahme beendet'
            }
            if (-not (Hat-Bild)) { throw 'Kein Bild von der Elgato (Elgato-Programm schließen?)' }
            # Vorlauf nur, wenn am Trading-PC eingeschaltet; sonst läuft bis zum Einstieg nichts mit
            $VorlaufAn = Vorlauf-Laeuft
            if (-not $Script:Name) {
                if ($Script:VorlaufGewuenscht -and -not $VorlaufAn) {
                    try { [void](Obs 'StartReplayBuffer'); $VorlaufAn = $true; Log 'Vorlauf an' } catch { }
                } elseif (-not $Script:VorlaufGewuenscht -and $VorlaufAn) {
                    try { [void](Obs 'StopReplayBuffer'); $VorlaufAn = $false; Log 'Vorlauf aus' } catch { }
                }
            }
            $Bereit = $true
            if (-not $Fehlgeschlagen) { $Fehler = '' }
        } catch {
            $Neu = $_.Exception.Message
            if ($Neu -ne $Fehler) { Log $Neu }
            $Fehler = $Neu
            if ($Neu -like '*nicht installiert*' -or $Neu -like '*Elgato nicht gefunden*') { $Script:SzeneOk = $false }
            if (-not $Script:Ws) { $Zugang = $null; $Script:SzeneOk = $false }   # nächstes Mal Zugang neu lesen
        }
        $Frei = $null
        try { $Frei = [math]::Floor((New-Object IO.DriveInfo ([IO.Path]::GetPathRoot($Ordner))).AvailableFreeSpace / 1GB) } catch { }
        $Status = @{ app = 'trade-aufnahme-empfaenger'; pc = $PC; bereit = ($Bereit -and -not $Fehlgeschlagen)
                     aufnahme = [bool]$Script:Name; name = $Script:Name; fehler = $Fehler; frei_gb = $Frei; vorlauf = $VorlaufAn } | ConvertTo-Json -Compress
        $Bytes = [Text.Encoding]::UTF8.GetBytes($Status)
        try { [void]$Udp.Send($Bytes, $Bytes.Length, $Rundruf) } catch { }
        if ($TradingPc) { try { [void]$Udp.Send($Bytes, $Bytes.Length, $TradingPc) } catch { } }
    }
    Start-Sleep -Milliseconds 200
}

# Ironbeam-Melder für Windows
# Ruft alle 10 Sekunden ins Heimnetz (UDP-Broadcast, Port 47811), ob Ironbeam auf
# diesem PC läuft und mit dem Internet verbunden ist. Der NixOS-PC hört mit und
# warnt dich, wenn Ironbeam hier offen ist. Nur lesen, nichts wird verändert.
# Einrichten: ironbeam-melder-einrichten.cmd doppelklicken (einmalig).
$Port = 47811
$PC = $env:COMPUTERNAME
$Udp = New-Object System.Net.Sockets.UdpClient
$Udp.EnableBroadcast = $true
$Ziel = New-Object System.Net.IPEndPoint ([System.Net.IPAddress]::Broadcast), $Port

while ($true) {
    $Laeuft = $false
    $Verbunden = $false
    try {
        $Prozesse = @(Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -like '*ironbeam*' })
        if ($Prozesse.Count -gt 0) {
            $Laeuft = $true
            $Verbindungen = @(Get-NetTCPConnection -State Established -OwningProcess $Prozesse.Id -ErrorAction SilentlyContinue |
                Where-Object { $_.RemoteAddress -notmatch '^(127\.|::1$)' })
            $Verbunden = $Verbindungen.Count -gt 0
        }
    } catch { }
    $Text = @{ app = 'ironbeam-melder'; pc = $PC; laeuft = $Laeuft; verbunden = $Verbunden } | ConvertTo-Json -Compress
    $Bytes = [System.Text.Encoding]::UTF8.GetBytes($Text)
    try { [void]$Udp.Send($Bytes, $Bytes.Length, $Ziel) } catch { }
    Start-Sleep -Seconds 10
}

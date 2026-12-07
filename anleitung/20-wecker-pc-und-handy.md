# Wecker auf PC und Handy

Du stellst eine Erinnerung einmal am PC. Zur Zeit klingeln **PC und Handy**.
Schaltest du auf einem Gerät aus, ist der Wecker auf **beiden** aus.

Automatisch dabei: die roten US-News (News-Wecker) und die festen Wecker
aus `einstellungen.nix` (z. B. NY-Opening).

## Einmal einrichten (5 Minuten)

1. Am Handy die kostenlose App **ntfy** installieren (Play Store, F-Droid oder App Store).
2. Am PC auf das **Wecker-Symbol** neben der Uhr klicken → **Handy verbinden**.
3. Den QR-Code mit dem Handy scannen. Klappt das nicht: in ntfy auf **+** tippen und den
   Kanalnamen eintippen, der unter dem QR-Code steht (Server bleibt `ntfy.sh`).
4. **Android:** ntfy → Einstellungen → **„Bei höchster Priorität dauerhaft alarmieren“** einschalten.
   Dann klingelt das Handy, bis du ausschaltest (sonst nur einmal).
   Falls Android fragt: ntfy darf „Nicht stören“ übergehen und im Hintergrund laufen.
5. Im Wecker-Menü **Test in 20 Sek.** drücken. PC und Handy klingeln.

## Benutzen

| Was | Wie |
|---|---|
| Wecker stellen | Wecker-Symbol → Uhrzeit (`14:30`, `+20` = in 20 Minuten, `8.12. 9:00`) und Text → **Stellen** |
| Schnell | **+10 / +30 / +60 Min** |
| Löschen | ✕ neben dem Wecker |
| Ausschalten am PC | **Aus (PC + Handy)** in der Meldung oder im Menü → Handy verstummt auch |
| Ausschalten am Handy | Knopf **„Aus (Handy + PC)“** in der Meldung → PC verstummt auch |

**Wichtig:** Am Handy den Knopf nehmen, nicht nur wegwischen. Wegwischen stoppt nur das Handy.
Nach 5 Minuten hört der PC von selbst auf und zeigt „Verpasster Wecker“.

## Gut zu wissen

- Auch wenn der PC aus ist, klingelt das Handy (die Meldung liegt bis zu 3 Tage vorher bei ntfy
  bereit; weiter entfernte Wecker plant der PC rechtzeitig nach).
- Der Kanalname ist dein Schlüssel. Er liegt nur auf deinem PC
  (`~/.config/nixos-config/wecker-sync.json`), nie auf GitHub. Wer ihn kennt, sieht deine Wecker-Texte.
- Tauchen am Handy fremde Meldungen auf (jemand kennt deinen Kanal): Wecker-Symbol →
  „Handy verbinden“ → **Neuen Kanal anlegen** (zweimal klicken). Deine Wecker bleiben, der alte
  Kanal ist tot. Am Handy in ntfy den alten Kanal löschen und den neuen QR-Code scannen.
- iPhone: Meldung mit Ton, aber kein Dauerklingeln, und Aus am PC entfernt sie dort nicht.
- Aus/an: `weckerSync` in `einstellungen.nix`. Eigener ntfy-Server: `weckerServer`.

## Für andere Programme

```
wecker-sync set --id news-abc-1 --at 2026-12-08T14:20:00+01:00 --title "Titel" --text "Text"
wecker-sync remove --id news-abc-1
wecker-sync list --prefix news-
wecker-sync status        # Exit 0 = eingerichtet
```

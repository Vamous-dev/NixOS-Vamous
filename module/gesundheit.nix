# ──────────────────────────────────────────────────────────────────────
# Wöchentlicher Gesundheitscheck (Sonntag 12 Uhr) + Befehl system-gesundheit.
# Prüft Festplatte (SMART), Temperatur/Drosselung, Speicherplatz, Dienste,
# Updates, Sicherung. Ergebnis: Meldung + Bericht in ~/Gesundheitsbericht.txt
# HIER MUSST DU NICHTS ÄNDERN.
# ──────────────────────────────────────────────────────────────────────
{ pkgs, lib, config, einstellungen, ... }:
let
  e = einstellungen;
  benutzer = e.benutzername;
  bericht = "/var/lib/gesundheit/bericht.txt";
  btrfs = (config.fileSystems."/".fsType or "") == "btrfs";

  pruefen = pkgs.writeShellApplication {
    name = "gesundheit-pruefen";
    runtimeInputs = with pkgs; [ coreutils gawk gnugrep smartmontools lm_sensors systemd util-linux git btrfs-progs findutils ];
    text = ''
      mkdir -p /var/lib/gesundheit
      tmp="$(mktemp)"
      probleme=0
      ok()      { echo "  ✅ $*" >> "$tmp"; }
      problem() { echo "  ❌ $*" >> "$tmp"; probleme=$((probleme + 1)); }
      titel()   { printf '\n%s\n' "$*" >> "$tmp"; }

      echo "GESUNDHEITSCHECK $(date '+%d.%m.%Y %H:%M') – Gerät ${e.geraet}" > "$tmp"

      titel "Festplatten (SMART)"
      for d in $(lsblk -dno NAME,TYPE | awk '$2=="disk"{print $1}'); do
        if smartctl -H "/dev/$d" >/dev/null 2>&1; then ok "/dev/$d gesund"
        else
          s=$?
          if (( s & 8 )); then problem "/dev/$d meldet Fehler – Daten sichern!"
          else ok "/dev/$d (kein SMART, z.B. USB-Stick)"; fi
        fi
      done

      titel "Temperatur"
      max="$(sensors 2>/dev/null | grep -oE '\+[0-9]+\.[0-9]°C' | tr -d '+°C' | sort -n | tail -n 1 || true)"
      if [[ -n "$max" ]]; then
        if (( ''${max%.*} >= 95 )); then problem "Höchste Temperatur jetzt: $max °C (zu heiß)"
        else ok "Höchste Temperatur jetzt: $max °C"; fi
      fi
      dross="$(journalctl -k --since '-7 days' -q 2>/dev/null | grep -ci 'temperature above threshold' || true)"
      if (( dross > 50 )); then problem "CPU wurde $dross-mal wegen Hitze gedrosselt (letzte 7 Tage). Lüfter reinigen?"
      else ok "Hitze-Drosselung: $dross-mal in 7 Tagen"; fi

      titel "Speicherplatz"
      while read -r ziel prozent; do
        p="''${prozent%\%}"
        if (( p >= 90 )); then problem "$ziel ist zu $prozent voll → system-aufraeumen"
        else ok "$ziel: $prozent belegt"; fi
      done < <(df --output=target,pcent / /home /boot 2>/dev/null | tail -n +2 | sort -u)

      titel "Dienste"
      kaputt="$(systemctl --failed --no-legend --plain | awk '{print $1}' | tr '\n' ' ')"
      if [[ -n "$kaputt" ]]; then problem "Fehlgeschlagen: $kaputt"; else ok "Alle Systemdienste laufen"; fi

      titel "Updates"
      lock="/home/${benutzer}/nixos-config/flake.lock"
      if [[ -f "$lock" ]]; then
        alter=$(( ( $(date +%s) - $(stat -c %Y "$lock") ) / 86400 ))
        if (( alter > 21 )); then problem "Letztes Update vor $alter Tagen → system-update"
        else ok "Letztes Update vor $alter Tagen"; fi
      fi

      ${lib.optionalString btrfs ''
        titel "Dateisystem (btrfs)"
        if btrfs device stats / 2>/dev/null | awk '$2 != 0 {f=1} END {exit !f}'; then
          problem "btrfs meldet Lese-/Schreibfehler (btrfs device stats /)"
        else ok "Keine Dateisystem-Fehler"; fi
      ''}

      ${lib.optionalString (e.sierraChartSicherung != "") ''
        titel "Sicherung Sierra Chart"
        s=${lib.escapeShellArg e.sierraChartSicherung}/aktuell
        if [[ -d "$s" ]]; then
          alter=$(( ( $(date +%s) - $(stat -c %Y "$s") ) / 86400 ))
          if (( alter > 7 )); then problem "Letzte Sicherung vor $alter Tagen (externe SSD angeschlossen?)"
          else ok "Letzte Sicherung vor $alter Tagen"; fi
        else problem "Noch keine Sicherung gefunden (externe SSD angeschlossen?)"; fi
      ''}

      printf '\nERGEBNIS: %s Problem(e)\n' "$probleme" >> "$tmp"
      install -m 644 "$tmp" ${bericht}
      echo "$probleme" > /var/lib/gesundheit/probleme
      rm -f "$tmp"
    '';
  };

  # Zeigt das Ergebnis als Meldung und legt den Bericht in den Home-Ordner
  melden = pkgs.writeShellApplication {
    name = "gesundheit-melden";
    runtimeInputs = with pkgs; [ coreutils libnotify gnugrep ];
    text = ''
      [[ -f ${bericht} ]] || exit 0
      cp ${bericht} "$HOME/Gesundheitsbericht.txt"
      n="$(cat /var/lib/gesundheit/probleme 2>/dev/null || echo 0)"
      if [[ "$n" == "0" ]]; then
        notify-send -a "Gesundheitscheck" "✅ PC ist gesund" "Bericht: ~/Gesundheitsbericht.txt"
      else
        notify-send -u critical -a "Gesundheitscheck" "❌ $n Problem(e) gefunden" "$(grep '❌' ${bericht} | head -n 5)"
      fi
    '';
  };

  befehl = pkgs.writeShellApplication {
    name = "system-gesundheit";
    runtimeInputs = with pkgs; [ coreutils systemd ];
    text = ''
      echo "Prüfe den PC (dauert ein paar Sekunden) ..."
      sudo systemctl start gesundheit.service
      cat ${bericht}
      ${melden}/bin/gesundheit-melden
    '';
  };
in
{
  # Festplatten laufend überwachen und bei Problemen sofort melden
  services.smartd = {
    enable = true;
    notifications.x11.enable = true;
    notifications.wall.enable = true;
  };
  services.btrfs.autoScrub = lib.mkIf btrfs {
    enable = true;
    interval = "monthly";
  };

  systemd.services.gesundheit = {
    description = "Gesundheitscheck";
    serviceConfig = { Type = "oneshot"; ExecStart = "${pruefen}/bin/gesundheit-pruefen"; };
  };
  systemd.timers.gesundheit = {
    wantedBy = [ "timers.target" ];
    timerConfig = { OnCalendar = "Sun 12:00"; Persistent = true; };
  };
  # Meldung kurz danach beim Benutzer (oder beim nächsten Anmelden)
  systemd.user.services.gesundheit-melden = {
    description = "Gesundheitscheck anzeigen";
    serviceConfig = { Type = "oneshot"; ExecStart = "${melden}/bin/gesundheit-melden"; };
  };
  systemd.user.timers.gesundheit-melden = {
    wantedBy = [ "timers.target" ];
    timerConfig = { OnCalendar = "Sun 12:05"; Persistent = true; };
  };

  environment.systemPackages = [
    befehl
    (pkgs.makeDesktopItem {
      name = "nixos-gesundheit";
      desktopName = "NixOS: Gesundheitscheck";
      exec = "${pkgs.writeShellScript "gesundheit-fenster" ''
        ${befehl}/bin/system-gesundheit
        echo
        read -rp "Fertig. Enter drücken zum Schließen ... " _
      ''}";
      terminal = true;
      icon = "utilities-system-monitor";
      categories = [ "System" ];
    })
  ];
}

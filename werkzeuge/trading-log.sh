# trading-log
#   Collects everything about the Sierra Chart and Ironbeam installation into
#   Dokumente/trading-log.txt and the clipboard, to send to Claude.
# Collect as much as possible, never stop halfway
set +e +o pipefail
dok="$(xdg-user-dir DOCUMENTS 2>/dev/null || true)"
[[ -n "$dok" && "$dok" != "$HOME" ]] || dok="$HOME/Dokumente"
mkdir -p "$dok"
ziel="$dok/trading-log.txt"
{
  echo "Trading log from $(date '+%d.%m.%Y %H:%M'), config version $(config_version)"
  for p in sierrachart ironbeam; do
    pre="$HOME/.local/share/wine-$p"
    echo
    echo "=== $p: $pre ==="
    if [[ -d "$pre" ]]; then
      echo "Z: points to: $(readlink "$pre/dosdevices/z:" 2>/dev/null || echo '?')"
      echo "--- program files (.exe) ---"
      find "$pre/drive_c" -maxdepth 4 -iname '*.exe' \
        \( -ipath '*sierra*' -o -ipath '*ironbeam*' \) -printf '%TY-%Tm-%Td %TH:%TM  %s  %p\n' 2>/dev/null | head -n 40
      echo "--- newest log files ---"
      find "$pre/drive_c" -maxdepth 6 \( -iname '*.log' -o -iname '*log*.txt' \) -printf '%T@ %p\n' 2>/dev/null \
        | sort -nr | head -n 3 | cut -d' ' -f2- | while IFS= read -r f; do
          echo ">> $f"
          tail -n 60 "$f" 2>/dev/null
        done
    else
      echo "(no Wine environment yet)"
    fi
  done
  for p in sierrachart ironbeam; do
    echo
    echo "=== last start of $p (output) ==="
    tail -n 80 "$PROTOKOLL_ORDNER/$p.log" 2>/dev/null || echo "(not started yet)"
  done
  for t in sierrachart-start sierrachart-install ironbeam-start ironbeam-install; do
    echo
    echo "=== step trace $t (last 60 lines) ==="
    tail -n 60 "$PROTOKOLL_ORDNER/$t-trace.log" 2>/dev/null || echo "(none)"
  done
  echo
  echo "=== our log (Sierra/Ironbeam lines) ==="
  grep -iE 'sierra|ironbeam' "$PROTOKOLL" 2>/dev/null | tail -n 40
} >"$ziel" 2>&1
wl-copy <"$ziel" 2>/dev/null || true
gruen "Saved: $ziel"
echo "   It's also in the clipboard: just paste it to Claude."

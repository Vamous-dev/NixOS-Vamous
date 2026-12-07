# sierra-mcp-install [--remove]
#
# Connects Claude (KI) with Sierra Chart over the open-source "Sierra Chart MCP"
# (github.com/EliaSupernova/sierra-chart-mcp, MIT licence). Claude can then READ your
# chartbooks, charts, studies, drawings and data. It can NEVER send orders: the project
# has no trading, position or account functions at all.
# We install it READ-ONLY: in the bridge study, "Allow Configuration Changes" is No by default.
#
#   sierra-mcp-install           → download (fixed, checked version), build, set up
#   sierra-mcp-install --remove  → remove everything again
spur_an sierra-mcp-install
# Fixed version that Claude has read through (no network, no order calls). Never "latest".
VERSION=67ecf3b180ed810187755423327e086e8292e83b
QUELLE="https://github.com/EliaSupernova/sierra-chart-mcp"
ZIEL="$HOME/.local/share/sierra-mcp"
WINEPREFIX="$HOME/.local/share/wine-sierrachart"
SC="$WINEPREFIX/drive_c/SierraChart"
DATEN="$SC/Data"
DESKTOP_KONFIG="$HOME/.config/Claude/claude_desktop_config.json"

desktop_eintrag() { # $1 = add | remove
  mkdir -p "$(dirname "$DESKTOP_KONFIG")"
  [[ -s "$DESKTOP_KONFIG" ]] || echo '{}' >"$DESKTOP_KONFIG"
  local neu
  if [[ "$1" == add ]]; then
    neu="$(jq '.mcpServers["sierra-mcp"] = {"command": "sierra-mcp-server", "args": []}' "$DESKTOP_KONFIG")"
  else
    neu="$(jq 'del(.mcpServers["sierra-mcp"])' "$DESKTOP_KONFIG")"
  fi
  printf '%s\n' "$neu" >"$DESKTOP_KONFIG"
}

if [[ "${1:-}" == "--remove" ]]; then
  if command -v claude >/dev/null 2>&1; then
    claude mcp remove --scope user sierra-mcp >/dev/null 2>&1 || true
  fi
  if [[ -f "$DESKTOP_KONFIG" ]]; then desktop_eintrag remove; fi
  rm -f "$DATEN/SierraMCPBridge_64.dll"
  rm -rf "$ZIEL"
  protokoll "SIERRA-MCP removed"
  gruen "✅ Sierra Chart MCP removed. In Sierra Chart remove the study 'Sierra MCP Bridge' from the chart."
  exit 0
fi

if [[ ! -f "$SC/SierraChart_64.exe" ]]; then
  rot "Sierra Chart is not installed yet. Click Sierra Chart in the dock first, then run this again."
  exit 1
fi
ACS="$SC/ACS_Source"
if [[ ! -f "$ACS/sierrachart.h" ]]; then
  rot "Sierra Chart's ACS_Source folder (sierrachart.h) is missing: $ACS"
  echo "   In Sierra Chart: Help → Download Currently Installed Version (restores all files), then try again."
  exit 1
fi

info "1/4 Downloading Sierra Chart MCP (fixed version ${VERSION:0:7}) ..."
mkdir -p "$ZIEL"
if [[ ! -d "$ZIEL/src/.git" ]]; then
  rm -rf "$ZIEL/src"
  git clone -q "$QUELLE" "$ZIEL/src"
fi
git -C "$ZIEL/src" fetch -q origin "$VERSION" 2>/dev/null || git -C "$ZIEL/src" fetch -q origin
git -C "$ZIEL/src" -c advice.detachedHead=false checkout -q --force "$VERSION"

info "2/4 Building the MCP server (Node.js) ..."
# --ignore-scripts: no install scripts from the npm packages run on your PC
npm --prefix "$ZIEL/src/server" ci --ignore-scripts --no-audit --no-fund --loglevel=error
( cd "$ZIEL/src/server" && node esbuild.mjs )
[[ -s "$ZIEL/src/server/dist/server.js" ]] || { rot "Server build failed."; exit 1; }

info "3/4 Building the bridge study for Sierra Chart (read-only) ..."
# Read-only by default: "Allow Configuration Changes" starts as No instead of Yes.
BAU="$(mktemp -d)"
cp "$ZIEL"/src/bridge/* "$BAU"/
sed -i 's/allow_configuration\.SetYesNo(1);/allow_configuration.SetYesNo(0);/' "$BAU/SierraMCPBridge.cpp"
grep -q 'allow_configuration.SetYesNo(0);' "$BAU/SierraMCPBridge.cpp" \
  || { rot "Could not switch the bridge to read-only. Stopped for safety."; rm -rf "$BAU"; exit 1; }
# Safety check like the project's own build: no order/position/account calls in the bridge
if grep -nE '(BuyEntry|BuyOrder|SellEntry|SellOrder|GetTradePosition|GetTradeAccount|TradeAccount|SendOrdersToTradeService|SubmitOrder|ModifyOrder|CancelOrder|DTCClient)' "$BAU"/*.cpp "$BAU"/*.h; then
  rot "The bridge contains trading calls. Stopped for safety."; rm -rf "$BAU"; exit 1
fi
export ZIG_GLOBAL_CACHE_DIR="$ZIEL/zig-cache" ZIG_LOCAL_CACHE_DIR="$ZIEL/zig-cache"
if ! zig c++ -target x86_64-windows-gnu -std=c++17 -O2 -shared \
    -isystem "$ACS" -I"$BAU" \
    "$BAU/BridgeCore.cpp" "$BAU/SierraAdapter.cpp" "$BAU/SierraMCPBridge.cpp" "$BAU/BridgeExports.cpp" \
    -o "$BAU/SierraMCPBridge_64.dll" 2>"$ZIEL/build.log"; then
  rot "Building the bridge failed. Details: $ZIEL/build.log"
  echo "   Send Claude the output of: tail -n 40 $ZIEL/build.log"
  rm -rf "$BAU"; exit 1
fi
mkdir -p "$DATEN/SierraMCP"
cp -f "$BAU/SierraMCPBridge_64.dll" "$DATEN/SierraMCPBridge_64.dll"
rm -rf "$BAU"

info "4/4 Connecting Claude ..."
if command -v claude >/dev/null 2>&1; then
  claude mcp remove --scope user sierra-mcp >/dev/null 2>&1 || true
  if claude mcp add --scope user sierra-mcp -- sierra-mcp-server >/dev/null 2>&1; then
    echo "   Claude (terminal): connected"
  else
    gelb "   Claude (terminal): couldn't connect automatically."
  fi
fi
desktop_eintrag add && echo "   Claude Desktop: connected (restart Claude Desktop once)"
protokoll "SIERRA-MCP installed (${VERSION:0:7})"

gruen "✅ Done. One last step in Sierra Chart (only once):"
cat <<'TEXT'
   1. Close and restart Sierra Chart (so it sees the new study).
   2. Open your main chart → Analysis → Studies → Add Custom Study.
   3. Choose "SierraMCPBridge" → "Sierra MCP Bridge" → Add.
   4. Settings of the study: Controller Instance = Yes.
      Leave "Allow Configuration Changes" = No (read-only, recommended).
   5. OK. Then ask Claude: "Check sierra_status".
TEXT

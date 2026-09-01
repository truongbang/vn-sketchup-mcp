#!/usr/bin/env bash
# vn-sketchup-mcp installer (macOS / Linux)
# - installs uv if missing
# - syncs Python deps (pins mcp<2 so it runs)
# - copies the SketchUp Ruby plugin into every detected SketchUp version (macOS)
# - prints the MCP config for Claude Code / Codex / Antigravity
#
# Run:  bash install.sh
set -euo pipefail
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
echo "vn-sketchup-mcp installer"
echo "Repo: $REPO_ROOT"

# --- 1. uv ---
if ! command -v uv >/dev/null 2>&1; then
  echo "[1/4] Installing uv..."
  curl -LsSf https://astral.sh/uv/install.sh | sh
  export PATH="$HOME/.local/bin:$PATH"
else
  echo "[1/4] uv found: $(command -v uv)"
fi

# --- 2. sync deps ---
echo "[2/4] Syncing Python deps (mcp<2)..."
uv sync --directory "$REPO_ROOT"

# --- 3. install the Ruby plugin (macOS SketchUp) ---
echo "[3/4] Installing SketchUp plugin..."
PLUGIN_SRC="$REPO_ROOT/su_mcp"
installed=0
SU_BASE="$HOME/Library/Application Support"
if [ -d "$SU_BASE" ]; then
  for d in "$SU_BASE"/SketchUp\ *; do
    plugins="$d/SketchUp/Plugins"
    if [ -d "$plugins" ]; then
      mkdir -p "$plugins/su_mcp"
      cp "$PLUGIN_SRC/su_mcp.rb"      "$plugins/su_mcp.rb"
      cp "$PLUGIN_SRC/extension.json" "$plugins/extension.json"
      cp "$PLUGIN_SRC/su_mcp/main.rb" "$plugins/su_mcp/main.rb"
      echo "      installed into $(basename "$d")"
      installed=$((installed+1))
    fi
  done
fi
if [ "$installed" -eq 0 ]; then
  echo "      No SketchUp Plugins folder found (macOS). On Windows use install.ps1;"
  echo "      or install su_mcp/ manually via Extension Manager."
fi

# --- 4. print MCP config ---
echo "[4/4] MCP server config (Claude Code / Codex / Antigravity):"
cat <<EOF

{
  "mcpServers": {
    "sketchup": {
      "command": "uv",
      "args": ["run", "--directory", "$REPO_ROOT", "vn-sketchup-mcp"]
    }
  }
}

EOF

if command -v claude >/dev/null 2>&1; then
  echo "Claude Code quick add:"
  echo "  claude mcp add sketchup -- uv run --directory \"$REPO_ROOT\" vn-sketchup-mcp"
fi

echo
echo "DONE. Next:"
echo "  1. Open SketchUp -> Extensions > MCP Server > Start Server (TCP port 9876)."
echo "  2. Add the config above to your MCP client, then restart it."
echo "  3. Keep SketchUp open while you use the tools."

# vn-sketchup-mcp installer (Windows / PowerShell)
# - installs uv if missing
# - syncs Python deps (pins mcp<2 so it runs)
# - copies the SketchUp Ruby plugin into every detected SketchUp version
# - prints the MCP config for Claude Code / Codex / Antigravity
#
# Run:  powershell -ExecutionPolicy Bypass -File install.ps1

$ErrorActionPreference = "Stop"
$RepoRoot = $PSScriptRoot
Write-Host "vn-sketchup-mcp installer" -ForegroundColor Cyan
Write-Host "Repo: $RepoRoot`n"

# --- 1. uv ---
$uv = (Get-Command uv -ErrorAction SilentlyContinue).Source
if (-not $uv) {
    Write-Host "[1/4] Installing uv..." -ForegroundColor Yellow
    powershell -ExecutionPolicy ByPass -c "irm https://astral.sh/uv/install.ps1 | iex"
    $uv = (Get-Command uv -ErrorAction SilentlyContinue).Source
    if (-not $uv) { $uv = "$env:USERPROFILE\.local\bin\uv.exe" }
} else {
    Write-Host "[1/4] uv found: $uv" -ForegroundColor Green
}

# --- 2. sync deps ---
Write-Host "[2/4] Syncing Python deps (mcp<2)..." -ForegroundColor Yellow
& $uv sync --directory $RepoRoot
Write-Host "      done." -ForegroundColor Green

# --- 3. install the Ruby plugin into every SketchUp version ---
Write-Host "[3/4] Installing SketchUp plugin..." -ForegroundColor Yellow
$pluginSrc = Join-Path $RepoRoot "su_mcp"
$installed = 0
Get-ChildItem "$env:APPDATA\SketchUp" -Directory -ErrorAction SilentlyContinue |
    Where-Object { $_.Name -like "SketchUp *" } | ForEach-Object {
        $plugins = Join-Path $_.FullName "SketchUp\Plugins"
        if (Test-Path $plugins) {
            New-Item -ItemType Directory -Force (Join-Path $plugins "su_mcp") | Out-Null
            Copy-Item (Join-Path $pluginSrc "su_mcp.rb")        (Join-Path $plugins "su_mcp.rb") -Force
            Copy-Item (Join-Path $pluginSrc "extension.json")   (Join-Path $plugins "extension.json") -Force
            Copy-Item (Join-Path $pluginSrc "su_mcp\main.rb")   (Join-Path $plugins "su_mcp\main.rb") -Force
            Write-Host "      installed into $($_.Name)" -ForegroundColor Green
            $installed++
        }
    }
if ($installed -eq 0) {
    Write-Host "      No SketchUp version found under %APPDATA%\SketchUp." -ForegroundColor Red
    Write-Host "      Open SketchUp once, then re-run, OR install su_mcp\ manually via Extension Manager." -ForegroundColor Red
}

# --- 4. print MCP config ---
Write-Host "[4/4] MCP server config (same shape for Claude Code / Codex / Antigravity):`n" -ForegroundColor Yellow
$uvJson = $uv -replace '\\','\\'
$repoJson = $RepoRoot -replace '\\','/'
$cfg = @"
{
  "mcpServers": {
    "sketchup": {
      "command": "$uvJson",
      "args": ["run", "--directory", "$repoJson", "vn-sketchup-mcp"]
    }
  }
}
"@
Write-Host $cfg -ForegroundColor White

if (Get-Command claude -ErrorAction SilentlyContinue) {
    Write-Host "`nClaude Code quick add:" -ForegroundColor Cyan
    Write-Host "  claude mcp add sketchup -- `"$uv`" run --directory `"$repoJson`" vn-sketchup-mcp"
}

Write-Host "`nDONE. Next:" -ForegroundColor Cyan
Write-Host "  1. Open SketchUp -> Extensions > MCP Server > Start Server (opens TCP port 9876)."
Write-Host "  2. Add the config above to your MCP client, then restart it."
Write-Host "  3. Keep SketchUp open while you use the tools."

#!/usr/bin/env bash
# Runs every automated check. Used locally and by CI (.github/workflows/ci.yml).
# Requires the Rokit-managed tools (run `rokit install` first).
set -euo pipefail
cd "$(dirname "$0")/.."

LUAU_LSP_VERSION="$(grep -oE 'luau-lsp@[0-9.]+' rokit.toml | cut -d@ -f2)"

echo "== Format (StyLua)"
stylua --check src tests

echo "== Lint (Selene)"
[ -f roblox.yml ] || selene generate-roblox-std
selene src

echo "== Type check (luau-lsp)"
if [ ! -f globalTypes.d.luau ]; then
	curl -sSfL -o globalTypes.d.luau \
		"https://raw.githubusercontent.com/JohnnyMorganz/luau-lsp/${LUAU_LSP_VERSION}/scripts/globalTypes.d.luau"
fi
rojo sourcemap default.project.json -o sourcemap.json
luau-lsp analyze --definitions=globalTypes.d.luau --sourcemap=sourcemap.json --base-luaurc=.luaurc src

echo "== Tests (Lune)"
lune run tests/run

echo "All checks passed."

#!/usr/bin/env bash
# Abre o jogo com argumentos e tempo limite, e mostra so erros e avisos. Uso: jogo.sh segundos --fotos=... | --medir=...
cd "$(dirname "$0")/.."; r=ferramentas/registro/jogo.txt; s=$1; shift
timeout "$s" "${GD:-/c/dev/ferramentas/godot-4.8/Godot_v4.8-stable_win64_console.exe}" --path jogo --resolution 1920x1080 --windowed -- "$@" > "$r" 2>&1; c=$?
echo "saida $c"; grep -vE '^\s*$|^Godot Engine|^Vulkan|^D3D12' "$r" | awk '!v[$0]++' | head -${LINHAS:-40}; exit $c

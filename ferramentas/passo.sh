#!/usr/bin/env bash
# Roda um script do Godot sem janela. Uso: passo.sh nome segundos. So vale se ele imprimir PRONTO.
cd "$(dirname "$0")/.."; mkdir -p ferramentas/registro; r=ferramentas/registro/$1.txt
timeout "$2" "${GD:-/c/dev/ferramentas/godot-4.8/Godot_v4.8-stable_win64_console.exe}" --headless --path jogo -s "res://assar/$1.gd" > "$r" 2>&1; s=$?
if [ $s = 0 ] && grep -q '^PRONTO' "$r"; then echo "ok    $1"; grep -E '^ *[a-z_]+: ' "$r"; exit 0; fi
echo "FALHA $1 (saida $s)"; grep -vE '^\s*$|^Godot Engine' "$r" | head -20; exit 1

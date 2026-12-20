#!/usr/bin/env bash
# Abre o jogo com argumentos, mostra erros e avisos, e encerra cedo se um script nao carregar.
# Uso: jogo.sh segundos --fotos=... | --medir=... | --roteiro_jogo=...   (GODOT_EXTRA: opcoes do motor)
cd "$(dirname "$0")/.."; r=ferramentas/registro/jogo.txt; s=$1; shift; : > "$r"
"${GD:-/c/dev/ferramentas/godot-4.8/Godot_v4.8-stable_win64.exe}" --path jogo --resolution 1920x1080 --windowed $GODOT_EXTRA -- "$@" > "$r" 2>&1 & p=$!
fim=$((SECONDS + s)); c=
while kill -0 $p 2>/dev/null; do
  if grep -qE 'Failed to load script|Parse Error' "$r"; then kill $p; c=3; echo "script com erro: encerrado"; break; fi
  if [ $SECONDS -ge $fim ]; then kill $p; c=124; echo "passou de $s s: encerrado"; break; fi
  sleep 0.3
done
wait $p 2>/dev/null; e=$?; c=${c:-$e}
echo "saida $c"; grep -vE '^\s*$|^Godot Engine|^Vulkan|^D3D12' "$r" | awk '!v[$0]++' | head -${LINHAS:-40}; exit $c

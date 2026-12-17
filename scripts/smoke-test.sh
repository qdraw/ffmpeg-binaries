#!/usr/bin/env bash
# Usage: smoke-test.sh <ffmpeg-binary> [runner-prefix...]
# Self-contained: builds a wav, renders it to a jpg, decodes/scales that jpg, reads from a pipe.
set -euo pipefail

bin=$1; shift
run=("$@")
ff() { "${run[@]}" "$bin" -hide_banner -loglevel error -y "$@"; }

py=$(command -v python3 || command -v python)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

"$py" - "$tmp/tone.wav" <<'PY'
import sys, wave, struct, math
w = wave.open(sys.argv[1], 'wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(44100)
w.writeframes(b''.join(struct.pack('<h', int(12000 * math.sin(2 * math.pi * 440 * i / 44100))) for i in range(44100)))
w.close()
PY

is_jpeg() { [ "$(head -c2 "$1" | od -An -tx1 | tr -d ' \n')" = "ffd8" ] && [ "$(wc -c < "$1")" -gt 500 ]; }

"${run[@]}" "$bin" -hide_banner -version | head -n1

echo "wav decode + showwavespic + mjpeg encode + image2 mux"
ff -i "$tmp/tone.wav" -filter_complex "showwavespic=s=320x120" -frames:v 1 "$tmp/wave.jpg"
is_jpeg "$tmp/wave.jpg"

echo "mjpeg demux/decode + scale + re-encode"
ff -f mjpeg -i "$tmp/wave.jpg" -vf scale=160:-1 -frames:v 1 "$tmp/scaled.jpg"
is_jpeg "$tmp/scaled.jpg"

echo "pipe protocol"
"${run[@]}" "$bin" -hide_banner -loglevel error -y -f mjpeg -i pipe:0 -frames:v 1 "$tmp/piped.jpg" < "$tmp/wave.jpg"
is_jpeg "$tmp/piped.jpg"

echo "network disabled"
if "${run[@]}" "$bin" -hide_banner -loglevel quiet -i http://127.0.0.1:1/x -f null - 2>/dev/null; then
  echo "unexpected success opening http URL"; exit 1
fi

echo "smoke test passed"

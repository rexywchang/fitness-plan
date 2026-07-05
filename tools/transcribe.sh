#!/usr/bin/env bash
# 一鍵下載 YouTube 音訊並轉錄成逐字稿(Selah 的影片管線)。
# 用法: ./tools/transcribe.sh <youtube-url> [<url>...]
# 需求: yt-dlp、ffmpeg、uvx(會自動拉 mlx-whisper;Apple Silicon)
# 輸出: $TRANSCRIBE_OUT(預設 ./transcripts)/<video-id>.txt 與 .title
set -euo pipefail

outdir="${TRANSCRIBE_OUT:-./transcripts}"
mkdir -p "$outdir"

for url in "$@"; do
  id=$(yt-dlp --get-id "$url")
  if [ -f "$outdir/$id.txt" ]; then
    echo "skip $id(已有逐字稿)"
    continue
  fi
  yt-dlp --get-title "$url" > "$outdir/$id.title" || true
  yt-dlp -f "18/bestaudio/best" -o "$outdir/$id.%(ext)s" "$url"
  src=$(ls "$outdir/$id".* | grep -vE '\.(txt|wav|title)$' | head -1)
  ffmpeg -i "$src" -vn -ar 16000 -ac 1 -c:a pcm_s16le "$outdir/$id.wav" -y -loglevel error
  uvx --from mlx-whisper mlx_whisper "$outdir/$id.wav" \
    --model mlx-community/whisper-large-v3-turbo \
    --output-dir "$outdir" --output-format txt
  rm -f "$outdir/$id.wav" "$src"
  echo "done $id: $(cat "$outdir/$id.title" 2>/dev/null || echo '?')"
done

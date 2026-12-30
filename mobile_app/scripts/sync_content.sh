#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MOBILE_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
REPO_ROOT="$(cd "${MOBILE_DIR}/.." && pwd)"

SRC_DIR="${1:-${REPO_ROOT}/backend/content_pipeline/output}"
DST_DIR="${2:-${MOBILE_DIR}/assets/content}"

for req in "${SRC_DIR}/manifest.json" "${SRC_DIR}/lessons" "${SRC_DIR}/audio/audio_manifest.json"; do
  if [[ ! -e "${req}" ]]; then
    echo "Error: missing required source path: ${req}" >&2
    exit 1
  fi
done

mkdir -p "${DST_DIR}/lessons" "${DST_DIR}/audio"

if command -v rsync >/dev/null 2>&1; then
  rsync -a "${SRC_DIR}/manifest.json" "${DST_DIR}/manifest.json"
  rsync -a --delete "${SRC_DIR}/lessons/" "${DST_DIR}/lessons/"
  rsync -a "${SRC_DIR}/audio/audio_manifest.json" "${DST_DIR}/audio/audio_manifest.json"
  for ch_dir in "${SRC_DIR}/audio"/C[0-9][0-9]; do
    [[ -d "${ch_dir}" ]] || continue
    ch_name="$(basename "${ch_dir}")"
    mkdir -p "${DST_DIR}/audio/${ch_name}"
    rsync -a --delete "${ch_dir}/" "${DST_DIR}/audio/${ch_name}/"
  done
else
  rm -rf "${DST_DIR}"
  mkdir -p "${DST_DIR}/lessons" "${DST_DIR}/audio"
  cp "${SRC_DIR}/manifest.json" "${DST_DIR}/manifest.json"
  cp -R "${SRC_DIR}/lessons/." "${DST_DIR}/lessons/"
  cp "${SRC_DIR}/audio/audio_manifest.json" "${DST_DIR}/audio/audio_manifest.json"
  for ch_dir in "${SRC_DIR}/audio"/C[0-9][0-9]; do
    [[ -d "${ch_dir}" ]] || continue
    cp -R "${ch_dir}" "${DST_DIR}/audio/"
  done
fi

lesson_count="$(find "${DST_DIR}/lessons" -maxdepth 1 -name '*.json' | wc -l | tr -d ' ')"
mp3_count="$(find "${DST_DIR}/audio" -name '*.mp3' | wc -l | tr -d ' ')"
echo "Synced content -> ${DST_DIR} (${lesson_count} lessons, ${mp3_count} MP3 files)"

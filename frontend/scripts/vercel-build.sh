#!/usr/bin/env bash
set -euo pipefail

if [ -z "${API_BASE_URL:-}" ]; then
  echo "ERROR: API_BASE_URL environment variable must be set in Vercel Project Settings (e.g. https://bh-finder-api.onrender.com/api)."
  exit 1
fi

FLUTTER_DIR="${HOME}/flutter"
if [ ! -d "${FLUTTER_DIR}" ]; then
  echo "[vercel-build] Cloning Flutter stable SDK..."
  git clone --depth 1 --branch stable https://github.com/flutter/flutter.git "${FLUTTER_DIR}"
fi

export PATH="${FLUTTER_DIR}/bin:${PATH}"

flutter config --enable-web --no-analytics
flutter pub get
flutter build web --release --dart-define="API_BASE_URL=${API_BASE_URL}"

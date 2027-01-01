#!/bin/bash
# Exporta el APK firmado. uso: apk.sh <salida.apk> [preset]   Necesita FIRMA=carpeta con gomazo.keystore y clave (nunca en el repositorio)
cd "$(dirname "$0")/.." || exit 1; [ -f "$FIRMA/gomazo.keystore" ] && [ -f "$FIRMA/clave" ] || { echo "falta FIRMA=carpeta con gomazo.keystore y clave"; exit 1; }
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$FIRMA/gomazo.keystore" GODOT_ANDROID_KEYSTORE_RELEASE_USER=gomazo GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="$(cat "$FIRMA/clave")"
godot --headless --path . --import > /dev/null 2>&1; godot --headless --path . --export-release "${2:-Android}" "$1" 2>&1 | grep -E "ERROR|rror:|WARNING" | grep -v "still in use"; ls -la "$1" && apksigner verify --print-certs "$1" 2>&1 | grep -E "DN|SHA-256" | head -2

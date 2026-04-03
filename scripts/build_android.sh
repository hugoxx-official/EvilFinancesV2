#!/bin/bash
# =============================================================================
# NeonFinance - Build APK Android
# =============================================================================

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"

echo "════════════════════════════════════════"
echo "  NeonFinance — Build Android APK"
echo "════════════════════════════════════════"
echo ""

cd "$PROJECT_ROOT"

flutter pub get

echo "🔨 Compilando APK release..."
flutter build apk --release --split-per-abi

echo ""
echo "✅ APKs generados en:"
ls build/app/outputs/flutter-apk/*.apk 2>/dev/null || echo "  build/app/outputs/apk/release/"
echo ""
echo "Para instalar en dispositivo conectado:"
echo "  flutter install"

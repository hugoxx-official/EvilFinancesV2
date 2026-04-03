#!/bin/bash
# =============================================================================
# NeonFinance - Modo desarrollo web (hot reload)
# =============================================================================

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"

echo "════════════════════════════════════════"
echo "  NeonFinance — Dev Web (hot reload)"
echo "════════════════════════════════════════"
echo ""

cd "$PROJECT_ROOT"

flutter pub get

echo "🚀 Arrancando flutter run -d chrome..."
echo "   La app se abrirá en Chrome automáticamente."
echo "   Presiona 'r' para hot reload, 'R' para hot restart."
echo ""

flutter run -d chrome --web-port 8090

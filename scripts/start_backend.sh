#!/bin/bash
# =============================================================================
# NeonFinance - Arrancar Backend de Sincronización
# =============================================================================

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
BACKEND_DIR="$PROJECT_ROOT/backend"

echo "════════════════════════════════════════"
echo "  NeonFinance — Backend de Sincronización"
echo "════════════════════════════════════════"
echo ""

# Check dart
if ! command -v dart &> /dev/null; then
  echo "❌ Error: Dart SDK no encontrado. Instala Flutter/Dart primero."
  exit 1
fi

cd "$BACKEND_DIR"

echo "📦 Instalando dependencias del backend..."
dart pub get

echo ""
echo "🚀 Arrancando servidor en http://localhost:${PORT:-8080}"
echo "   Presiona Ctrl+C para detener."
echo ""

PORT=${PORT:-8080} dart run bin/server.dart

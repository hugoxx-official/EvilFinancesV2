#!/bin/bash
# =============================================================================
# NeonFinance - Compilar y servir versión Web
# =============================================================================

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"

echo "════════════════════════════════════════"
echo "  NeonFinance — Versión Web"
echo "════════════════════════════════════════"
echo ""

# Check flutter
if ! command -v flutter &> /dev/null; then
  echo "❌ Error: Flutter no encontrado. Instala Flutter SDK primero."
  echo "   https://docs.flutter.dev/get-started/install"
  exit 1
fi

cd "$PROJECT_ROOT"

echo "📦 Instalando dependencias Flutter..."
flutter pub get

echo ""
echo "🔧 Verificando sqlite3.wasm para sqflite web..."
if [ ! -f "$PROJECT_ROOT/web/sqlite3.wasm" ]; then
  echo "   sqlite3.wasm no encontrado. Ejecutando setup..."
  cd "$PROJECT_ROOT"
  dart run sqflite_common_ffi_web:setup || {
    echo "⚠️  Setup falló. Descargando sqlite3.wasm manualmente..."
    curl -L -o "$PROJECT_ROOT/web/sqlite3.wasm" \
      "https://github.com/simolus3/sqlite3.dart/releases/download/sqlite3-2.4.0/sqlite3.wasm"
  }
  echo "   ✅ sqlite3.wasm listo"
else
  echo "   ✅ sqlite3.wasm ya existe"
fi

echo ""
echo "🔨 Compilando para web..."
flutter build web --release --web-renderer canvaskit

echo ""
echo "✅ Build completado en build/web/"
echo ""
echo "🌐 Sirviendo en http://localhost:8090"
echo "   Presiona Ctrl+C para detener."
echo ""

# Serve the built web output.
# NOTE: Python's built-in http.server does NOT send 'application/wasm' for .wasm
# files, which causes: "TypeError: Failed to execute 'compile' on 'WebAssembly':
# Incorrect response MIME type."
# We use serve_wasm.py which registers the correct MIME type and COOP/COEP headers
# required by Flutter's skwasm renderer.
if command -v python3 &> /dev/null; then
  python3 "$SCRIPT_DIR/serve_wasm.py" 8090 "$PROJECT_ROOT/build/web"
elif command -v npx &> /dev/null; then
  # npx serve also handles WASM MIME types correctly
  echo "ℹ️  Python3 no encontrado, usando npx serve..."
  cd "$PROJECT_ROOT/build/web"
  npx serve -p 8090 --cors
else
  echo "⚠️  Python3 y Node.js no encontrados."
  echo "   Instala Python3 o Node.js para servir la app."
  echo "   Alternativa manual:"
  echo "     cd build/web && python3 scripts/serve_wasm.py 8090"
fi

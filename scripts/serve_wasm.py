#!/usr/bin/env python3
"""
Servidor HTTP para Flutter Web con soporte correcto de MIME types.
Necesario porque Python's http.server no incluye application/wasm por defecto,
lo que causa: "TypeError: Failed to execute 'compile' on 'WebAssembly':
Incorrect response MIME type. Expected 'application/wasm'."
"""

import http.server
import mimetypes
import sys
import os

# Registrar MIME types requeridos por Flutter Web / WebAssembly
mimetypes.add_type('application/wasm',       '.wasm')
mimetypes.add_type('application/javascript', '.js')
mimetypes.add_type('application/json',       '.json')
mimetypes.add_type('text/css',               '.css')
mimetypes.add_type('image/png',              '.png')
mimetypes.add_type('image/x-icon',           '.ico')

PORT = int(sys.argv[1]) if len(sys.argv) > 1 else 8090
DIRECTORY = sys.argv[2] if len(sys.argv) > 2 else os.getcwd()


class WasmHandler(http.server.SimpleHTTPRequestHandler):
    """Handler con headers correctos para Flutter Web + WASM."""

    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory=DIRECTORY, **kwargs)

    def guess_type(self, path):
        # Forzar application/wasm para archivos .wasm
        if str(path).endswith('.wasm'):
            return 'application/wasm'
        return super().guess_type(path)

    def end_headers(self):
        # Headers necesarios para SharedArrayBuffer (skwasm requiere COOP/COEP)
        self.send_header('Cross-Origin-Opener-Policy',   'same-origin')
        self.send_header('Cross-Origin-Embedder-Policy', 'require-corp')
        super().end_headers()

    def log_message(self, fmt, *args):
        # Suprimir logs de assets estáticos para no saturar la consola
        path = args[0] if args else ''
        if any(ext in str(path) for ext in ['.wasm', '.js', '.dart']):
            print(f'[WASM] {fmt % args}')
        # Silenciar el resto de assets para mantener la consola limpia


if __name__ == '__main__':
    os.chdir(DIRECTORY)
    with http.server.HTTPServer(('localhost', PORT), WasmHandler) as httpd:
        print(f'Servidor Flutter Web corriendo en http://localhost:{PORT}')
        print(f'Directorio: {DIRECTORY}')
        print('Presiona Ctrl+C para detener.')
        print()
        try:
            httpd.serve_forever()
        except KeyboardInterrupt:
            print('\nServidor detenido.')

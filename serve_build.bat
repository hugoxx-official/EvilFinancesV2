@ECHO OFF
TITLE EvilFinance — Serve Production Build
COLOR 0B

ECHO.
ECHO  ╔══════════════════════════════════════╗
ECHO  ║   EvilFinance — Production Build     ║
ECHO  ║   Servidor con soporte WASM correcto ║
ECHO  ╚══════════════════════════════════════╝
ECHO.
ECHO  NOTA: No uses "python -m http.server" directamente.
ECHO  Ese servidor NO envia el MIME type correcto para .wasm,
ECHO  causando: "TypeError: Incorrect response MIME type. Expected 'application/wasm'"
ECHO.

SET PROJECT_DIR=%~dp0
SET FLUTTER=C:\Users\hugui\OneDrive\Escritorio\flutter\bin\flutter.bat
SET BUILD_DIR=%PROJECT_DIR%build\web
SET SERVE_SCRIPT=%PROJECT_DIR%scripts\serve_wasm.py

:: Verificar Flutter
IF NOT EXIST "%FLUTTER%" (
    ECHO [ERROR] No se encontro flutter.bat en: %FLUTTER%
    ECHO Edita este .bat y ajusta la variable FLUTTER a tu ruta real.
    PAUSE
    EXIT /B 1
)

:: Ir al directorio del proyecto
CD /D "%PROJECT_DIR%"

ECHO [1/3] Verificando sqlite3.wasm (requerido por sqflite web)...
IF NOT EXIST "%PROJECT_DIR%web\sqlite3.wasm" (
    ECHO      Descargando sqlite3.wasm...
    where curl >NUL 2>&1 && (
        curl -L -o "%PROJECT_DIR%web\sqlite3.wasm" "https://github.com/simolus3/sqlite3.dart/releases/download/sqlite3-2.4.0/sqlite3.wasm"
    ) || (
        ECHO [WARN] curl no disponible, ejecutando dart setup...
        dart run sqflite_common_ffi_web:setup
    )
) ELSE (
    ECHO      OK - sqlite3.wasm existe
)

ECHO [2/3] Compilando para web (release)...
CALL "%FLUTTER%" build web --release --web-renderer canvaskit
IF ERRORLEVEL 1 (
    ECHO [ERROR] flutter build web fallo
    PAUSE
    EXIT /B 1
)

ECHO.
ECHO [3/3] Iniciando servidor con MIME types correctos para WASM...
ECHO       Accede en: http://localhost:8090
ECHO       Pulsa Ctrl+C para detener.
ECHO.

:: Abrir navegador tras 3 segundos
START /B CMD /C "TIMEOUT /T 3 >NUL && START http://localhost:8090"

:: Intentar con Python3 primero (maneja application/wasm correctamente)
where python3 >NUL 2>&1
IF NOT ERRORLEVEL 1 (
    python3 "%SERVE_SCRIPT%" 8090 "%BUILD_DIR%"
    GOTO END
)

where python >NUL 2>&1
IF NOT ERRORLEVEL 1 (
    python "%SERVE_SCRIPT%" 8090 "%BUILD_DIR%"
    GOTO END
)

:: Fallback: npx serve (tambien maneja WASM correctamente)
where npx >NUL 2>&1
IF NOT ERRORLEVEL 1 (
    ECHO Python no encontrado, usando npx serve...
    CD /D "%BUILD_DIR%"
    npx serve -p 8090 --cors
    GOTO END
)

ECHO.
ECHO [ERROR] No se encontro Python3 ni Node.js.
ECHO Instala uno de ellos para servir la app, o ejecuta manualmente:
ECHO   python scripts\serve_wasm.py 8090 build\web
ECHO.

:END
PAUSE

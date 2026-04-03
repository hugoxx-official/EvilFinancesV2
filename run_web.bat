@ECHO OFF
TITLE EvilFinance — Dev Server
COLOR 0B

ECHO.
ECHO  ╔══════════════════════════════════════╗
ECHO  ║         EvilFinance Dev Server       ║
ECHO  ║     Iniciando en localhost:8080      ║
ECHO  ╚══════════════════════════════════════╝
ECHO.

:: Rutas del proyecto y Flutter
SET PROJECT_DIR=%~dp0
SET FLUTTER=C:\Users\hugui\OneDrive\Escritorio\flutter\bin\flutter.bat

:: Comprobar que Flutter existe
IF NOT EXIST "%FLUTTER%" (
    ECHO [ERROR] No se encontro flutter.bat en:
    ECHO         %FLUTTER%
    ECHO.
    ECHO Edita este .bat y ajusta la variable FLUTTER a tu ruta real.
    PAUSE
    EXIT /B 1
)

:: Ir al directorio del proyecto
CD /D "%PROJECT_DIR%"

ECHO [1/3] Instalando dependencias...
CALL "%FLUTTER%" pub get
IF ERRORLEVEL 1 (
    ECHO [ERROR] flutter pub get fallo
    PAUSE
    EXIT /B 1
)

ECHO.
ECHO [2/3] Verificando sqlite3.wasm (requerido por sqflite web)...
IF NOT EXIST "%PROJECT_DIR%web\sqlite3.wasm" (
    ECHO      Archivo no encontrado. Ejecutando dart run sqflite_common_ffi_web:setup ...
    CD /D "%PROJECT_DIR%"
    dart run sqflite_common_ffi_web:setup
    IF ERRORLEVEL 1 (
        ECHO [WARN] Setup automatico fallo. Descargando sqlite3.wasm manualmente...
        where curl >NUL 2>&1 && (
            curl -L -o "%PROJECT_DIR%web\sqlite3.wasm" "https://github.com/simolus3/sqlite3.dart/releases/download/sqlite3-2.4.0/sqlite3.wasm"
        )
    )
) ELSE (
    ECHO      OK - sqlite3.wasm existe
)

ECHO.
ECHO [3/3] Levantando servidor web en http://localhost:8080
ECHO       Pulsa Ctrl+C para detener
ECHO.

:: Abre el navegador tras 5 segundos en segundo plano
START /B CMD /C "TIMEOUT /T 5 >NUL && START http://localhost:8080"

:: Lanzar servidor web (sin abrir Chrome automaticamente, accesible desde cualquier browser)
CALL "%FLUTTER%" run -d web-server --web-port 8080 --web-hostname localhost

PAUSE

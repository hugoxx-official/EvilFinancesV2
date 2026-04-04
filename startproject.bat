@echo off
REM ╔══════════════════════════════════════════════╗
REM ║   EvilFinance — startproject.bat             ║
REM ║   Levanta backend + Flutter web en localhost ║
REM ╚══════════════════════════════════════════════╝

setlocal enabledelayedexpansion

set ROOT=%~dp0
set BACKEND_DIR=%ROOT%backend
if "%BACKEND_PORT%"=="" set BACKEND_PORT=8080
if "%FLUTTER_PORT%"=="" set FLUTTER_PORT=5000

echo.
echo ╔══════════════════════════════════════╗
echo ║   EvilFinance — startproject         ║
echo ╚══════════════════════════════════════╝
echo.

REM ─── Verificar dependencias ────────────────
where dart >nul 2>&1
if errorlevel 1 (
    echo [ERROR] 'dart' no encontrado. Instala Dart SDK.
    pause
    exit /b 1
)

where flutter >nul 2>&1
if errorlevel 1 (
    echo [ERROR] 'flutter' no encontrado. Instala Flutter SDK.
    pause
    exit /b 1
)

REM ─── Instalar dependencias del backend ─────
echo [EvilFinance] Instalando dependencias del backend...
cd /d "%BACKEND_DIR%"
call dart pub get --quiet
if errorlevel 1 (
    echo [ERROR] Fallo al instalar dependencias del backend
    pause
    exit /b 1
)
echo [OK] Backend: dependencias OK

REM ─── Iniciar backend ───────────────────────
echo [EvilFinance] Iniciando backend en puerto %BACKEND_PORT%...
start "EvilFinance Backend" cmd /k "set PORT=%BACKEND_PORT% && dart run bin/server.dart"

REM Esperar 3 segundos
timeout /t 3 /nobreak >nul

REM ─── Verificar backend ─────────────────────
curl -s "http://127.0.0.1:%BACKEND_PORT%" >nul 2>&1
if errorlevel 1 (
    echo [WARN] Backend puede no estar listo aun, continuando...
) else (
    echo [OK] Backend activo en http://127.0.0.1:%BACKEND_PORT%
)

REM ─── Instalar dependencias Flutter ─────────
cd /d "%ROOT%"
echo [EvilFinance] Instalando dependencias Flutter...
call flutter pub get --quiet
echo [OK] Flutter: dependencias OK

REM ─── Habilitar web ─────────────────────────
call flutter config --enable-web --quiet 2>nul

REM ─── Iniciar Flutter Web ───────────────────
echo [EvilFinance] Iniciando Flutter Web en puerto %FLUTTER_PORT%...
start "EvilFinance Flutter Web" cmd /k "flutter run -d web-server --web-port %FLUTTER_PORT% --web-hostname 0.0.0.0"

echo.
echo ╔══════════════════════════════════════════════════╗
echo ║   EvilFinance corriendo en localhost             ║
echo ║                                                  ║
echo ║   App Web:  http://localhost:%FLUTTER_PORT%            ║
echo ║   Backend:  http://localhost:%BACKEND_PORT%            ║
echo ║   API Sync: http://localhost:%BACKEND_PORT%/api/sync   ║
echo ║                                                  ║
echo ║   Cierra las ventanas para detener los servicios ║
echo ╚══════════════════════════════════════════════════╝
echo.

pause

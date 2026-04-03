@echo off
echo ============================================
echo   NeonFinance - Setup Script
echo   Premium Financial Control App
echo ============================================
echo.

:: Check Flutter installation
where flutter >nul 2>nul
if %errorlevel% neq 0 (
    echo [ERROR] Flutter SDK no encontrado.
    echo.
    echo Instala Flutter desde: https://docs.flutter.dev/get-started/install/windows
    echo Luego añade flutter\bin a tu PATH del sistema.
    echo.
    pause
    exit /b 1
)

echo [OK] Flutter SDK encontrado
flutter --version
echo.

:: Initialize Flutter project scaffolding (native platform files)
echo [1/4] Inicializando proyecto Flutter...
echo.

:: Create a temporary project to get native files
if not exist "android" (
    echo Generando archivos nativos Android...
    flutter create --project-name neon_finance --org com.neonfinance --platforms android .
    echo.
    echo [OK] Archivos Android generados
) else (
    echo [OK] Directorio android/ ya existe
)
echo.

:: Install dependencies
echo [2/4] Instalando dependencias...
flutter pub get
echo.

:: Verify setup
echo [3/4] Verificando configuracion...
flutter doctor --android-licenses 2>nul
echo.

echo [4/4] Verificacion final...
flutter analyze --no-fatal-infos --no-fatal-warnings 2>nul
echo.

echo ============================================
echo   Setup completado!
echo ============================================
echo.
echo Comandos disponibles:
echo   flutter run              - Ejecutar en emulador/dispositivo
echo   flutter run -d chrome    - Ejecutar en navegador
echo   flutter build apk        - Generar APK
echo.
echo Para generar el APK de release:
echo   flutter build apk --release
echo   El APK estara en: build\app\outputs\flutter-apk\app-release.apk
echo.
pause

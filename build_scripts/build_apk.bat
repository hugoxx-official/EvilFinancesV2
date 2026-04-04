@echo off
echo ================================================
echo  Build APK Release - EvilFinance
echo ================================================
echo.

cd /d "%~dp0.."

set FLUTTER=%USERPROFILE%\OneDrive\Escritorio\flutter\bin\flutter.bat

if not exist "%FLUTTER%" (
  echo [ERROR] No se encontro flutter en: %FLUTTER%
  echo Edita este script y ajusta la ruta a flutter.bat
  pause
  exit /b 1
)

if not exist "android\app\evilfinance.jks" (
  echo [AVISO] No hay keystore. Ejecuta primero: generar_keystore.bat
  echo Se usara firma de debug.
  echo.
)

echo [1/4] Limpiando build anterior...
call "%FLUTTER%" clean

echo.
echo [2/4] Descargando dependencias...
call "%FLUTTER%" pub get

echo.
echo [3/4] Generando iconos desde logo.png...
call "%FLUTTER%" pub run flutter_launcher_icons

echo.
echo [4/4] Compilando APK release...
call "%FLUTTER%" build apk --release --split-per-abi

echo.
echo ================================================
if exist "build\app\outputs\flutter-apk\app-arm64-v8a-release.apk" (
  echo  [OK] APKs generados en:
  echo  build\app\outputs\flutter-apk\
  echo.
  echo  Archivos:
  dir /b "build\app\outputs\flutter-apk\*.apk"
  echo.
  echo  Para la mayoria de telefonos modernos usa:
  echo  app-arm64-v8a-release.apk
) else (
  echo  [ERROR] No se genero el APK. Revisa los errores arriba.
)
echo ================================================
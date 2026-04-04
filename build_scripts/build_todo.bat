@echo off
echo ================================================
echo  BUILD COMPLETO - EvilFinance (Web + APK)
echo ================================================
echo.

cd /d "%~dp0.."

set FLUTTER=%USERPROFILE%\OneDrive\Escritorio\flutter\bin\flutter.bat

if not exist "%FLUTTER%" (
  echo [ERROR] Flutter no encontrado en: %FLUTTER%
  pause
  exit /b 1
)

REM ─── Generar keystore si no existe ───────────────
if not exist "android\app\evilfinance.jks" (
  echo [INFO] Generando keystore de firma...
  keytool -genkey -v ^
    -keystore "android\app\evilfinance.jks" ^
    -keyalg RSA -keysize 2048 -validity 10000 ^
    -alias evilfinance ^
    -storepass evilfinance123 -keypass evilfinance123 ^
    -dname "CN=EvilFinance, OU=App, O=EvilFinances, L=Madrid, ST=Madrid, C=ES"
  echo.
)

REM ─── Clean + pub get ─────────────────────────────
echo [1/6] Limpiando...
call "%FLUTTER%" clean

echo.
echo [2/6] Dependencias...
call "%FLUTTER%" pub get

REM ─── Generar iconos desde logo.png ───────────────
echo.
echo [3/6] Generando iconos del launcher desde logo.png...
call "%FLUTTER%" pub run flutter_launcher_icons

REM ─── Build Web ───────────────────────────────────
echo.
echo [4/6] Compilando WEB...
call "%FLUTTER%" build web --release --base-href "/"

REM ─── Build APK ───────────────────────────────────
echo.
echo [5/6] Compilando APK...
call "%FLUTTER%" build apk --release --split-per-abi

REM ─── Copiar resultados ───────────────────────────
echo.
echo [6/6] Preparando archivos de entrega...

if not exist "dist" mkdir dist
if not exist "dist\web" mkdir dist\web
if not exist "dist\android" mkdir dist\android

REM Copiar web
xcopy /E /Y /Q "build\web\*" "dist\web\"

REM Copiar APKs
if exist "build\app\outputs\flutter-apk\app-arm64-v8a-release.apk" (
  copy /Y "build\app\outputs\flutter-apk\app-arm64-v8a-release.apk" "dist\android\EvilFinance-arm64.apk" >nul
)
if exist "build\app\outputs\flutter-apk\app-armeabi-v7a-release.apk" (
  copy /Y "build\app\outputs\flutter-apk\app-armeabi-v7a-release.apk" "dist\android\EvilFinance-arm32.apk" >nul
)
if exist "build\app\outputs\flutter-apk\app-x86_64-release.apk" (
  copy /Y "build\app\outputs\flutter-apk\app-x86_64-release.apk" "dist\android\EvilFinance-x86.apk" >nul
)

echo.
echo ================================================
echo  BUILD COMPLETADO
echo  ─────────────────────────────────────────────
echo  WEB   → dist\web\          ^(subir al hosting^)
echo  APK   → dist\android\      ^(compartir para instalar^)
echo.
echo  HOSTING WEB GRATIS:
echo  • netlify.com/drop — arrastra la carpeta dist\web
echo  • vercel.com       — conecta tu repo de GitHub
echo  • github.com/pages — activa GitHub Pages
echo ================================================
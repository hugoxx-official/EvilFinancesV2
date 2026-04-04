@echo off
echo ================================================
echo  Generando keystore para EvilFinance (Android)
echo ================================================
echo.

set KEYSTORE_PATH=%~dp0..\android\app\evilfinance.jks

keytool -genkey -v ^
  -keystore "%KEYSTORE_PATH%" ^
  -keyalg RSA ^
  -keysize 2048 ^
  -validity 10000 ^
  -alias evilfinance ^
  -dname "CN=EvilFinance, OU=App, O=EvilFinances, L=Madrid, ST=Madrid, C=ES"

echo.
if exist "%KEYSTORE_PATH%" (
  echo [OK] Keystore generado en: android\app\evilfinance.jks
  echo.
  echo Ahora ejecuta: build_apk.bat
) else (
  echo [ERROR] No se pudo generar el keystore.
  echo Asegurate de tener Java instalado (JDK).
)
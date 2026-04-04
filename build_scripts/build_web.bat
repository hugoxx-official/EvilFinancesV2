@echo off
echo ================================================
echo  Build WEB Release - EvilFinance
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

echo [1/4] Limpiando build anterior...
call "%FLUTTER%" clean

echo.
echo [2/4] Descargando dependencias...
call "%FLUTTER%" pub get

echo.
echo [3/4] Generando iconos desde logo.png...
call "%FLUTTER%" pub run flutter_launcher_icons

echo.
echo [4/4] Compilando para web (release)...
call "%FLUTTER%" build web --release --base-href "/"

echo.
echo ================================================
if exist "build\web\index.html" (
  echo  [OK] Web generada en: build\web\
  echo.
  echo  COMO SUBIR A UN HOST:
  echo  ─────────────────────────────────────────────
  echo  NETLIFY  ^(gratis^): arrastra la carpeta build\web a netlify.com/drop
  echo  VERCEL   ^(gratis^): instala vercel CLI y ejecuta: vercel build\web
  echo  GITHUB   ^(gratis^): sube build\web a rama gh-pages de tu repo
  echo  APACHE   ^(propio^): copia build\web al DocumentRoot del servidor
  echo  ─────────────────────────────────────────────
  echo.
  echo  La carpeta build\web contiene todos los archivos listos para subir.
) else (
  echo  [ERROR] No se genero el build web. Revisa los errores arriba.
)
echo ================================================
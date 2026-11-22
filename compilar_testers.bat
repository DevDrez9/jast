@echo off
rem Jast - APK para testers: siempre contra el servidor (sin modo demo).
rem Cambia SERVIDOR si el back esta en otra direccion (sin "/" al final). Debe ser https.
rem Genera un APK por arquitectura (mucho mas liviano que el universal de 81 MB):
rem   Jast-testers.apk          -> arm64 (casi todos los celulares actuales)
rem   Jast-testers-armv7.apk    -> celulares viejos de 32 bits
set SERVIDOR=https://82xmdjxm-4000.brs.devtunnels.ms
cd /d "%~dp0"
echo INICIO > compilacion_testers.txt
echo Compilando Jast para testers contra %SERVIDOR% ... (se cierra solo al terminar)
call flutter pub get >> compilacion_testers.txt 2>&1
call flutter build apk --release --split-per-abi --dart-define=USE_MOCK=false --dart-define=ALLOW_DEMO=false --dart-define=API_URL=%SERVIDOR% >> compilacion_testers.txt 2>&1
set OUT=build\app\outputs\flutter-apk
if exist %OUT%\app-arm64-v8a-release.apk copy /Y %OUT%\app-arm64-v8a-release.apk Jast-testers.apk >> compilacion_testers.txt
if exist %OUT%\app-armeabi-v7a-release.apk copy /Y %OUT%\app-armeabi-v7a-release.apk Jast-testers-armv7.apk >> compilacion_testers.txt
echo FIN >> compilacion_testers.txt

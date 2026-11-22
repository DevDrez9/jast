@echo off
cd /d "%~dp0"
echo INICIO > ejecucion.txt
echo Instalando JOTA en el emulador... (deja esta ventana abierta mientras pruebas)
call flutter pub get >> ejecucion.txt 2>&1
call flutter run -d emulator >> ejecucion.txt 2>&1
echo FIN >> ejecucion.txt

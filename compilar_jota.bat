@echo off
cd /d "%~dp0"
echo INICIO > compilacion.txt
echo Compilando JOTA... (se cierra solo al terminar)
call flutter pub get >> compilacion.txt 2>&1
call flutter build apk --debug >> compilacion.txt 2>&1
echo FIN >> compilacion.txt

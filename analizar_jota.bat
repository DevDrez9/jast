@echo off
cd /d "%~dp0"
echo INICIO > analisis.txt
echo Analizando JOTA... (se cierra solo al terminar)
call flutter pub get >> analisis.txt 2>&1
call flutter analyze --no-fatal-infos --no-fatal-warnings >> analisis.txt 2>&1
echo FIN >> analisis.txt

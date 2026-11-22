@echo off
rem Jast - Actualiza la capa de red (DTOs, endpoints y clientes) con el openapi del back y la verifica.
rem Usar cada vez que el back cambie su API. Cambia SERVIDOR si el back esta en otra direccion (sin "/" al final).
rem Resultado en actualizar_api.txt. Si algo sale mal, la capa anterior queda en _tmp_claude\red_antes_actualizar.tgz
set SERVIDOR=https://82xmdjxm-4000.brs.devtunnels.ms
cd /d "%~dp0"
echo INICIO > actualizar_api.txt
where python >nul 2>nul && (set PY=python) || (set PY=py)
if not exist _tmp_claude mkdir _tmp_claude
tar -czf _tmp_claude\red_antes_actualizar.tgz lib\core\network tool\gen\openapi.json >> actualizar_api.txt 2>&1
echo Bajando %SERVIDOR%/api/docs-json ...
curl -fsS -H "X-Tunnel-Skip-AntiPhishing-Page: true" "%SERVIDOR%/api/docs-json" -o tool\gen\openapi_nuevo.json >> actualizar_api.txt 2>&1
if errorlevel 1 (
  echo ERROR: no se pudo bajar %SERVIDOR%/api/docs-json. No se cambio nada. >> actualizar_api.txt
  goto fin
)
move /Y tool\gen\openapi_nuevo.json tool\gen\openapi.json >> actualizar_api.txt
echo Generando la capa de red ...
%PY% tool\gen\generate.py >> actualizar_api.txt 2>&1
if errorlevel 1 (
  echo ERROR en generate.py: se restaura la capa anterior. >> actualizar_api.txt
  tar -xzf _tmp_claude\red_antes_actualizar.tgz >> actualizar_api.txt 2>&1
  goto fin
)
echo Analizando ...
call flutter pub get >> actualizar_api.txt 2>&1
call flutter analyze --no-fatal-infos --no-fatal-warnings >> actualizar_api.txt 2>&1
if errorlevel 1 (
  echo HAY ERRORES DE ANALISIS: revisar arriba. Para volver atras: tar -xzf _tmp_claude\red_antes_actualizar.tgz >> actualizar_api.txt
)
:fin
echo FIN >> actualizar_api.txt
echo Listo. Revisa actualizar_api.txt

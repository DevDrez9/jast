@echo off
rem Jast - crea la llave de firma de release (una sola vez).
rem GUARDA el archivo .jks y la contrasena: sin ellos no podras actualizar
rem la app en Play Store.
cd /d "%~dp0"
if exist android\app\upload-keystore.jks (
  echo Ya existe android\app\upload-keystore.jks. No se crea otra.
  pause
  exit /b
)
set KEYTOOL=keytool
where keytool >nul 2>nul || set KEYTOOL="%ProgramFiles%\Android\Android Studio\jbr\bin\keytool.exe"
set /p PASS=Contrasena para la llave (minimo 6 caracteres, sin espacios): 
set /p NOMBRE=Nombre del responsable o empresa: 
%KEYTOOL% -genkeypair -v -keystore android\app\upload-keystore.jks -storetype JKS -keyalg RSA -keysize 2048 -validity 10000 -alias upload -storepass %PASS% -keypass %PASS% -dname "CN=%NOMBRE%, O=Jast, L=La Paz, C=BO"
if not exist android\app\upload-keystore.jks (
  echo No se pudo crear la llave. Revisa que Android Studio este instalado.
  pause
  exit /b
)
(
echo storePassword=%PASS%
echo keyPassword=%PASS%
echo keyAlias=upload
echo storeFile=upload-keystore.jks
) > android\key.properties
echo.
echo Listo: android\app\upload-keystore.jks y android\key.properties
echo Huella SHA-256 (pasala al back para los enlaces de Compartir):
%KEYTOOL% -list -v -keystore android\app\upload-keystore.jks -alias upload -storepass %PASS% | findstr SHA256
echo.
echo Haz una copia de upload-keystore.jks y de la contrasena en un lugar seguro.
pause

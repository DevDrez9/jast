# E2E local de Jota Store

Con BackJast en el puerto 4000 y microlive en el 4100, ejecuta desde la raíz del proyecto. Usa Node 26 y las cuentas del seed. Puedes definir `SEED_TEST_PASSWORD` si cambiaste la contraseña del seed. Usa un entorno de pruebas. La batería realiza compras y pagos simulados y deja historial de órdenes, chats y notificaciones.

## Teléfono Android

Conecta el teléfono y acepta la depuración USB. El script configura los cuatro puertos y comprueba los dos servicios desde el PC.

```powershell
powershell -ExecutionPolicy Bypass -File e2e/preparar-telefono.ps1
```

Abre el menú de la app, desactiva el modo demo y selecciona modo servidor con `http://localhost:4000`. Pasa `-Serial <serie>` si hay más de un USB. Usa `-Apagar` para quitar los reverse de prueba y apagar stayon.

## Runner

```powershell
node e2e/run.mjs
node e2e/run.mjs --solo=auth,catalogo,compra-chat,ventas,entrega,admin,chat,lives,notificaciones
node e2e/run.mjs --solo=compra-chat,admin --json="$env:TEMP\jota-e2e.json"
```

El JSON se guarda por defecto en la carpeta temporal del sistema. El runner devuelve 1 si hay fallos y 2 si los argumentos son inválidos. `[N/A config]` indica que el flag apaga el flujo. Los rechazos requeridos por la configuración se comprueban y cuentan como OK cuando coinciden. `[N/A seguidores]` indica que la tienda está por debajo del mínimo. Otros N/A detallan el dato o requisito que falta.

## Habilitar lives

En la base local de pruebas, el script anuncia el cambio y pide escribir `SI`. Si `/config` aún devuelve el mínimo anterior, reinicia BackJast. Si la tienda tiene cero seguidores, el comprador seed puede seguirla desde la app o puedes usar la opción temporal del runner.

```powershell
powershell -ExecutionPolicy Bypass -File e2e/habilitar-lives.ps1
$env:E2E_FOLLOW_FIRST = '1'
node e2e/run.mjs --solo=lives
Remove-Item Env:E2E_FOLLOW_FIRST
powershell -ExecutionPolicy Bypass -File e2e/habilitar-lives.ps1 -Restaurar
```

Las pruebas de socket usan `socket.io-client` de la instalación local de microlive en `C:/Proyectos/Jast/microlive`. Para verificar la publicación y los eventos de stock en un live nuevo, usa el proveedor de media fake y define `LIVES_SERVICE_SECRET` en el entorno.

Las tres baterías fechadas quedan como referencia histórica. Usa `run.mjs` para la configuración actual.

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
node e2e/run.mjs --solo=registro,cuenta,tienda,extras
node e2e/run.mjs --solo=compra-chat,admin --json="$env:TEMP\jota-e2e.json"
```

El JSON se guarda por defecto en la carpeta temporal del sistema. El runner devuelve 1 si hay fallos y 2 si los argumentos son inválidos. `[N/A config]` indica que el flag apaga el flujo. Los rechazos requeridos por la configuración se comprueban y cuentan como OK cuando coinciden. `[N/A seguidores]` indica que la tienda está por debajo del mínimo. Otros N/A detallan el dato o requisito que falta.

Las cuatro suites se pueden ejecutar juntas o por separado. Las cuentas que se crean para las pruebas usan nombres y correos E2E. Las solicitudes de login respetan el cupo de cinco por minuto. Si otra ejecución agotó el cupo, el runner registra el HTTP 429 como `[N/A throttle]`.

| Suite | Cobertura |
| --- | --- |
| `registro` | Alta y login de comprador y vendedor con CI, perfil, 2FA de vendedor, cambio de contraseña, duplicados y validación. Comprueba que la tienda es visible y que recibe la prueba gratuita de un mes. |
| `cuenta` | Perfil y ubicación preferida, direcciones, favoritos, tiendas seguidas y lectura de notificaciones. |
| `tienda` | Perfil, encargados, almacenes, planes, disponibilidad y ciclo de producto con tallas, stock e imagen PNG. El vendedor nuevo comprueba el bloqueo por KYC y publica tras una aprobación administrativa temporal y el alta de datos bancarios sintéticos. |
| `extras` | Portada, catálogo y búsqueda, categorías, destacados, ofertas, reseñas, enlaces, soporte, identidad, analítica, consultas administrativas y disponibilidad de ImgeJast y microlive. |

ImgeJast debe responder en el puerto 3003. Puedes cambiarlo con `E2E_IMAGE_URL`. Para intentar crear una reseña, ejecuta `--solo=compra-chat,extras`. La orden de esa ejecución debe estar entregada y con el pago ya liberado. La suite usa los resultados de la compra existente.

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

## Carga local

Con Node 26 y los tres servicios levantados, ejecuta en un entorno de pruebas:

```powershell
node e2e/carga.mjs
node e2e/carga.mjs --etapas=5 --duracion=5
node e2e/carga.mjs --escenarios=a,b,c --etapas=10,50,100 --duracion=30 --json="$env:TEMP\jota-carga.json"
```

Los escenarios son **a** público, **b** comprador, **c** tienda/admin, **d** escrituras,
**e** ImgeJast y **f** sockets. Las etapas HTTP duran 30 s con 10, 50, 100 y 200
usuarios por defecto. En **d** se serializan las escrituras sobre el carrito seed,
con un ciclo cada 2 s como máximo. Se retira el artículo agregado y los mensajes
marcados «Carga E2E» quedan en un único chat porque la API no permite borrarlos.
Reserva las cuentas seed para esta prueba mientras dure la ejecución.

**e** usa `/` como comprobación de ImgeJast. Define `E2E_CARGA_UPLOAD` con la ruta
`/uploads/...` de una imagen pública de prueba si el catálogo no contiene una local.
**f** requiere un live de prueba activo y la instalación local de `socket.io-client`
en microlive. Por defecto usa 10, 50 y 200 conexiones y las mantiene 20 s por etapa.
`--etapas` también reemplaza las etapas de sockets. El runner informa qué pruebas
se omitieron por falta de datos o credenciales.

El resumen muestra intentos por segundo y latencias p50/p95/p99 en milisegundos.
Los 429 cuentan dentro de 4xx y también se muestran por separado. Indican que el
throttler está protegiendo el servicio. Los RPS y percentiles incluyen esos
rechazos, así que para medir la capacidad sin ese límite hay que elevar el
throttler en un entorno de pruebas. Los 5xx, errores de red y comprobaciones de
salud fallidas dan código de salida 1. El runner imprime la ruta del JSON, que se
guarda por defecto en la carpeta temporal del sistema.

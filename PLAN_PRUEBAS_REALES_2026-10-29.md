# Jast: plan de pruebas reales front + back

**Fecha:** 29-10-2026 · **Front:** `jota_store` 0.3.0+3 · **Uso:** checklist para el día en que el back esté desplegado. Marcar `[x]` lo que funciona y anotar al lado lo que no (con la hora, para buscarlo en el log).

---

## 0. Antes de empezar

### Back (lo confirma quien lo despliega)
- [ ] `GET /health` → `status: ok` y `meilisearch.inSync: true`
- [ ] `npm run db:seed:large -- --reset` corrido (fotos por rubro, cuentas de cada rol). Guardar la **tabla de cuentas** que imprime al final
- [ ] `GET /products?q=falda` devuelve resultados; `GET /products` trae la tarjeta (`imageUrl`, `seller.averageRating`)
- [ ] Pasarela en **sandbox** con webhook (`POST /orders/webhook/payment`) funcionando. Sin esto no se puede probar el pago → custodia → entrega → liberación
- [ ] Correo funcionando (Resend con dominio): códigos de cambio de contacto y recuperar contraseña
- [ ] Dirección del servidor estable con **https** (la versión para testers no acepta http)

### Front
1. Si el back cambió su API: correr **`actualizar_api.bat`** (baja `/api/docs-json`, regenera la capa de red y analiza). Revisar `actualizar_api.txt`: debe terminar sin errores de análisis. Si hay errores, la capa anterior queda en `_tmp_claude\red_antes_actualizar.tgz`.
2. Correr **`analizar_jota.bat`** → `analisis.txt` debe decir `No issues found` (o solo avisos).
3. Para probar uno mismo con logs: VS Code → *Run › Start Debugging* con el celular conectado. En el menú lateral de la app: **Modo demo apagado**, servidor correcto, **Probar conexión** en verde.
4. Para testers: editar `SERVIDOR` en **`compilar_testers.bat`** y correrlo → `Jast-testers.apk` (arm64) y `Jast-testers-armv7.apk`. Esa versión no tiene modo demo ni editor de servidor.
5. Logs: en depuración, la consola de VS Code muestra cada pedido (`*** Request ***` / `*** Response ***`, respuestas recortadas a 1500 caracteres) y cada `DioException`.

### Cuentas
Login por **celular** con la contraseña del seed (`SEED_TEST_PASSWORD`, por defecto la del archivo del seed). Seed de carga: una cuenta por rol desde `+59179900001` (comprador, tienda, encargado, repartidor, depósito, soporte, postulante, admin; ver la tabla del seed). Seed base: `+59170000001` a `+59170000009`.

---

## 1. Sin sesión
- [ ] Portada: destacados, tiendas destacadas, lista «Recientes» con fotos, precio, oferta tachada y ★ de la tienda (sin ★ si la tienda no tiene reseñas)
- [ ] Scroll hasta abajo: se cargan más productos (de 20 en 20) con un indicador abajo
- [ ] «Más vistos»: cambia el orden
- [ ] Categorías (todas las del back) y ciudad (bloques «En <ciudad>» / «Del resto de Bolivia»)
- [ ] Búsqueda: «falda», «mascotas», nombre de una tienda; seguir bajando en los resultados
- [ ] Servidor apagado o muy lento: a los 30 s aparece el error con «Reintentar», no cuadros de carga para siempre
- [ ] Detalle: fotos, stock, tienda, descripción, **«Elige tu talla» y «Medidas por talla»** en ropa y calzado
- [ ] Tienda pública: productos agrupados por día (no «Antes»), reseñas, «Acerca de» con la descripción
- [ ] Carrito, favoritos y notificaciones piden iniciar sesión

## 2. Comprador
- [ ] Login, cerrar sesión, «Tu sesión expiró» (vence el token) → vuelve al login con el mensaje
- [ ] Registro de una cuenta nueva (correo propio para recibir códigos)
- [ ] Olvidé mi contraseña → código de 6 dígitos por correo → contraseña nueva
- [ ] Mis datos: cambiar nombre; cambiar **correo** y **celular** con contraseña + código (el de celular llega al correo); tras el celular, entrar con el número nuevo
- [ ] Direcciones: crear con zona y pin en el mapa, editar, borrar, elegir la principal
- [ ] Favoritos: guardar desde la tarjeta y el detalle, ver «Mis guardados» con foto y oferta, quitar; un producto pausado aparece como no disponible
- [ ] Carrito: agregar **sin talla** en ropa → pide talla; con talla → se agrega; cambiar cantidad; quitar; productos de dos tiendas
- [ ] Cotizar: envío local, interciudad y prioritario según la dirección; totales iguales a los del back
- [ ] Checkout → QR de pago; «Guardar QR en la galería»; pagar en **sandbox** → la compra pasa a pagada (socket o al refrescar)
- [ ] «Comprar ahora» desde el detalle (con talla)
- [ ] QR vencido: no pagar → vence → «Pagué un QR que venció» → reporte enviado
- [ ] Cancelar una compra no pagada
- [ ] Mis compras: estados, seguimiento del envío, **PIN** y **QR de entrega**, confirmar recepción
- [ ] Reseña de una compra entregada; editarla; borrarla
- [ ] Disputa («Tengo un problema») con fotos → aparece en «Mis reclamos» → respuesta del admin
- [ ] Ayuda y reclamos → «Otro problema» (GENERAL con tema y fotos)
- [ ] Chat con la tienda desde el producto; mensajes en tiempo real; contador de no leídos; filtro anti-contacto (enviar un teléfono → aviso/strike)
- [ ] Notificaciones: bandeja, marcar leída, marcar todas; tocar una abre la pantalla correcta
- [ ] Push (solo con Firebase configurado): llega con la app cerrada y abre el enlace

## 3. Tienda (y encargado)
- [ ] Plan: ver «Mi plan», cambiar de plan (QR), renovación automática
- [ ] Verificación de identidad (CI frente, dorso, selfie) y cuenta bancaria
- [ ] Publicar producto con fotos, **tallas y medidas** (ropa o calzado) y valor de compra → aparece en el catálogo con «Elige tu talla»
- [ ] Editar (incluidas las medidas), pausar, reactivar, eliminar
- [ ] Oferta: crear, ver el precio tachado en el catálogo, cancelar
- [ ] Destacar un producto o la tienda (QR) y usar un premio de destacado
- [ ] Ventas: nueva venta pagada → «Marcar listo» → etiqueta QR → recoge el repartidor
- [ ] «Escribir al comprador» desde la venta pagada
- [ ] Ganancias y liquidaciones; venta con **pago a la tienda fallido** (aviso y qué hacer)
- [ ] Responder una reseña
- [ ] Encargados: agregar (máx. 4), permisos, desactivar; el encargado entra y ve ventas y chats
- [ ] Logo y descripción de la tienda → se ven en la tienda pública

## 4. Repartidor y depósito
- [ ] Postulación (datos + identidad) → el admin la aprueba
- [ ] Pool de envíos prioritarios: tomar, recoger, salir, entregar con **PIN** o QR, entrega fallida
- [ ] Rutas estándar: aceptar, iniciar, paradas en orden, «Llegué», recojo fallido
- [ ] GPS en segundo plano (notificación fija «Jast: compartiendo tu ubicación») y mapa en vivo del admin
- [ ] Ganancias (día/semana)
- [ ] Depósito: recibir con QR y a mano, inventario por estante, faltantes, generar rutas, despachar interciudad

## 5. Admin y soporte
- [ ] Panel: indicadores, **Reindexar búsqueda del catálogo**
- [ ] Buscar órdenes (#JST, correo, celular, tienda; filtros); detalle; «Reintentar pago a la tienda»
- [ ] Disputas: resolver con reembolso total o parcial; tickets GENERAL con nota
- [ ] Verificar o rechazar el reporte de un QR vencido
- [ ] Moderar: bajar y restituir una publicación (la tienda ve «Bajado por Jast»)
- [ ] Identidad y solicitudes de repartidor: aprobar y rechazar
- [ ] Zonas, depósitos, tarifas de delivery e interciudad, planes, tarifas de destacado
- [ ] Usuarios: banear, reactivar, reiniciar strikes; log de auditoría
- [ ] Categorías y subcategorías (con medidas obligatorias) → la app las ve al instante (caché del back)

## 6. Al terminar
- [ ] Anotar los fallos con hora, cuenta, pantalla y el `DioException` o la respuesta del log
- [ ] Separar en «front» y «back» y pasar la lista

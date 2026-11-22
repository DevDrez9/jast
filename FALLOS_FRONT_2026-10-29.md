# Jast: fallos del FRONT (prueba en el celular)

**Fecha:** 29-10-2026 · **App:** `jota_store`, build de depuración en un Galaxy S10 (SM-G973F), controlada con scrcpy · **Servidor:** `https://82xmdjxm-4000.brs.devtunnels.ms` · **Cuentas:** seed base, comprador `70000002`, tienda `70000003`, repartidor `70000006` y admin `70000001`

El back está en `FALLOS_BACK_2026-10-29.md`. Los fallos que son de los dos lados aparecen en ambos archivos.

---

## 0. Arreglado durante la prueba

| # | Fallo | Arreglo |
|---|---|---|
| A1 | **Cerrar sesión trababa la app.** `logout()` leía `devicesProvider` y `favoritesProvider` desde `AuthNotifier`. Los dos observan `sessionScopeProvider` → `authProvider`, así que Riverpod lanzaba `CircularDependencyError` (`auth_provider.dart:762`). El diálogo quedaba abierto y, en depuración, aparecía «Jast no responde» | El token push pasó a ser estático (`DevicesNotifier.thisDeviceToken`). `logout()` llama directo a `devicesApiProvider.remove()` y ya no toca `favoritesProvider`, que se reconstruye solo al cambiar la sesión |
| A2 | **El login mostraba «Ocurrió un error inesperado» con la contraseña correcta.** El token se guardaba, pero `_afterLogin()` lanzaba el mismo error circular y el `catch` lo convertía en error. La sesión aparecía recién al reabrir la app. Afectaba al login, al 2FA y al registro | Con la API, `_afterLogin()` ya no lee esos providers. `MyApp` (`main.dart`) escucha `sessionScopeProvider` y, al iniciar sesión, llama a `syncFromDevice()` y `registerThisDevice()`. La lista `_device` de `FavoritesNotifier` es estática para que los guardados sin sesión sobrevivan al reconstruirse |

Archivos: `lib/core/auth/auth_provider.dart`, `lib/core/providers/devices_provider.dart`, `lib/core/providers/favorites_provider.dart`, `lib/main.dart`. Respaldos en `_tmp_claude/*.bak_2026-10-29`.
Comprobado: la app compila, cerrar sesión funciona, y la tienda y el repartidor entran a la primera. **Falta correr `analizar_jota.bat`**: desde aquí no pude ejecutar `flutter analyze`.

---

## 1. Fallos

| # | Prioridad | Fallo | Dónde |
|---|---|---|---|
| F1 | **Alta** | Una dirección nueva no se guarda («Teléfono inválido») y el formulario se cierra perdiendo lo escrito | `addresses_screen.dart:199` |
| F2 | **Alta** | Repartidor: el envío tomado aparece en **Historial** y no en «En curso» hasta salir a entregar | `orders_provider.dart:1858` `riderHasTask` |
| F3 | **Alta** | Repartidor: el detalle del envío **no se actualiza** después de tomar, recoger, salir o reportar la entrega fallida | detalle del envío (repartidor) |
| F4 | **Alta** | «Medidas por talla»: los números **no se ven** y un error de validación bloquea publicar sin mensaje | `measurements_editor.dart` |
| F5 | Media | Si `GET /categories` falla al abrir la app, la fila queda solo con «Todos» y **no se reintenta** | `catalog_provider.dart` `CategoriesNotifier` |
| F6 | Media | Admin, «Mapa en vivo»: se queda **cargando para siempre** | `admin_logistics_v4_screens.dart` `AdminLiveMapScreen` |
| F7 | Media | Tocar la notificación «Consulta recibida» abre **«Verifica tu identidad»** | `notification_history_screen.dart:53` |
| F8 | Media | Se muestra el **UUID completo** y la fila se desborda («RIGHT OVERFLOWED BY 116–131 PIXELS») | `rider_shipment_card.dart:47`, tickets del admin, títulos |
| F9 | Media | Log de auditoría: la columna «Administrador» muestra el UUID con mayúsculas como si fuera un nombre | pantalla de auditoría |
| F10 | Media | Checkout: si falla el QR, el mensaje dice «Quita ese producto o elige otra dirección», que no corresponde | finalizar compra |
| F11 | Baja | Admin: título «Admin Dashboard» casi invisible (texto oscuro sobre rojo) y textos en inglés | `admin_dashboard_screen.dart` |
| F12 | Baja | Publicar: el departamento arranca en **Santa Cruz** aunque la tienda es de La Paz | formulario de producto |
| F13 | Baja | Detalle del producto: el botón se lee «Comprar a…» | `product_detail_screen.dart` |
| F14 | Baja | El teclado se abre solo al volver a una pantalla | buscador de la portada, formulario de dirección |
| F15 | Baja | El mapa de la dirección no se centra en la zona elegida | formulario de dirección |
| F16 | Baja | Tallas desordenadas en el detalle: «L, S, XS» | selector de talla |
| F17 | Baja | Admin, usuarios: buscar «70000002» no encuentra nada y no avisa «Sin resultados» | Usuarios y sanciones |
| F18 | Baja | Oferta cancelada: dice «Terminó el 5 nov 2026» (la fecha prevista), no la fecha en que se canceló | Mis ofertas |
| F19 | Baja | Chat: se muestra el texto crudo «[MENSAJE OCULTO: Infracción de políticas de seguridad detectada]» | conversación |
| F20 | Baja | Salir de «Publicar producto» con datos escritos no pide confirmación | formulario de producto |

### F1 · Teléfono con espacio en direcciones (Alta)

El campo arranca con `'+591 '` (con espacio) y se envía `_phone.text.trim()`, es decir `+591 70000002`. Respuesta: `400 {"message":["Teléfono inválido"]}`. La pantalla vuelve a la lista con el aviso y se pierde lo escrito (zona, pin, referencia). Editar una dirección existente sí funciona porque el celular viene sin prefijo.

El mismo relleno con espacio está en `admin_riders_screen.dart:81` (alta de repartidor) y en `store_profile_screen.dart:81` (celular de recojo de la tienda).

**Arreglo:** antes de enviar, normalizar con `phone.replaceAll(RegExp(r'[\s-]'), '')`. Si el back responde con error, no cerrar el formulario.

### F2 · Envío en curso clasificado como historial (Alta)

```dart
if (s.dropoffRiderId == riderId) return s.status == DeliveryStatus.inTransit; // corta aquí
if (s.pickupRiderId != riderId) return false;
```

En el envío prioritario local, el mismo repartidor recoge y entrega, así que la primera línea devuelve `false` mientras está asignado o recogido. Probado con el envío `97bf24ad…`: asignado → Historial (1); recogido → Historial; en camino → recién pasa a «En curso (1)».

**Arreglo propuesto:**

```dart
bool riderHasTask(Shipment s, String riderId) {
  final pickup = s.pickupRiderId == riderId;
  final dropoff = s.dropoffRiderId == riderId;
  if (!pickup && !dropoff) return false;
  return switch (s.status) {
    DeliveryStatus.assigned || DeliveryStatus.pickedUp => pickup || (dropoff && !s.isIntercity),
    DeliveryStatus.inTransit => dropoff || !s.isIntercity,
    _ => false,
  };
}
```

### F3 · Detalle del envío sin refrescar (Alta)

Después de cada acción aparece el aviso del back («Envío tomado», «Recojo registrado», «En camino. Pide el PIN al entregar.», «Entrega fallida reportada…»), pero la pantalla sigue con el botón anterior («Tomar envío», «Salir a entregar», «Confirmar entrega»). Para ver el estado nuevo hay que salir y volver a entrar. El repartidor puede tocar dos veces la misma acción.

**Arreglo:** después de cada acción, actualizar el envío con la respuesta o volver a pedir `GET /delivery/shipments/:id`, e invalidar la lista.

### F4 · Medidas por talla ilegibles (Alta)

Cada talla es un `Row` con 4 a 6 `TextFormField` dentro de `Expanded`. Con el `contentPadding` del tema, cada casilla mide unos 40 dp y el número no se ve: ni al escribirlo ni el que ya existe (por ejemplo, el «Jean recto azul» con tallas 30 y 32). El `labelText` (Largo, Cintura…) tampoco se lee. Si una medida no pasa la validación (`1–300`), la casilla queda roja y «Publicar producto» no hace nada ni muestra un mensaje.

**Arreglo:** una fila por medida (talla × campo) o un `Wrap` con casillas de ancho fijo (unos 72 dp) y la etiqueta arriba. Al fallar la validación, desplazar hasta el campo y mostrar el error.

### F5 · Categorías sin reintento (Media)

`CategoriesNotifier.load()` se llama una sola vez, en el constructor, y el `catch` está vacío. Si ese pedido falla (túnel lento, red al despertar el teléfono), la portada solo muestra «Todos». Deslizar para refrescar no lo arregla, hay que reiniciar la app. Pasó dos veces durante la prueba. `GET /categories` responde bien: 9 categorías.

**Arreglo:** si la lista está vacía, reintentar en el refresh de la portada y cuando vuelve la conexión, o usar un `FutureProvider` con error y «Reintentar».

### F6 · Mapa en vivo sin fin (Media)

`Timer.periodic(10 s)` llama a `ref.invalidate(adminMapProvider(null))`. Si `GET /admin/delivery/map` tarda más de 10 s por el túnel, el pedido se reinicia antes de terminar. Además, `V4Async` vuelve a mostrar la ruedita en cada refresco. Más de 35 s esperando sin datos y sin error.

**Arreglo:** no invalidar si sigue cargando, conservar el valor anterior durante el refresco (`skipLoadingOnRefresh`) y poner un tope de 30 s con «Reintentar».

### F7 · Notificación de soporte abre la verificación de identidad (Media)

La notificación «Consulta recibida» llega con tipo `SECURITY` y sin `link`. `notificationRoute(NotificationType.security)` la manda a `/auth/kyc`. El front debería llevar `SECURITY` sin link a la bandeja o a `/support/mine`, no a la verificación. Al back también se le pide el `link` (ver back B3).

### F8 · UUID completo en pantalla (Media)

Aparece en las tarjetas de «Envíos disponibles» e Historial del repartidor (`Text(shipment.id)` sin `Flexible`, se corta el estado y la tarifa), en el título del detalle del envío, en las tarjetas del panel de tickets del admin y en el título del ticket. **Arreglo:** mostrar el código corto (`#JST-06B14F02` o los primeros 8 caracteres) con `Flexible` y `ellipsis`.

### F9 · Log de auditoría (Media)

La columna «Administrador» muestra cosas como «2c418978 E8a8 4ebb…» o «F02357c2 Bcbc 4e0d…»: el id del usuario pasado por el formateador de nombres. Si el back no manda el nombre, mostrar el correo o «Sistema»/«Admin». La tabla además se corta a la derecha y no se ve la acción.

### F10 · Mensaje de error del checkout (Media)

Ante `400 "Fallo al generar la orden o el código QR. El stock fue liberado."` la app dice «No se creó ningún pedido. Quita ese producto o elige otra dirección». El problema era el QR (ver back B1), no el producto ni la dirección. Mostrar el mensaje del back y «Intenta de nuevo en unos minutos».

---

## 2. Funciona

- **Sin sesión:** portada, destacados, tiendas destacadas, «Recientes» y «Más vistos», scroll infinito (`page=2`), bloques «En la ciudad» y «Del resto de Bolivia», cambio de ciudad, filtro por categoría, búsqueda («falda»), detalle con «Elige tu talla» y «Medidas por talla», tienda pública (agrupada por día, reseñas, «Acerca de»), avisos «Ingresa a tu cuenta» en carrito, favoritos y notificaciones, validación del login, «Probar conexión» (876 ms).
- **Comprador:** favoritos (guardar y «Mis guardados»), carrito (pide talla, cantidad, quitar con «Deshacer»), cotización igual a la del back (280 + 12 + 1 = 293 Bs), chat con la tienda y filtro anti-contacto (mensaje oculto y strike), consulta «Otro problema» → «Mis reclamos» → notificación, cambiar el nombre, editar una dirección, «QR vencidos» vacío.
- **Tienda:** cambio de modo, «Mi tienda» con ganancia por unidad, pausar y reactivar, crear y cancelar una oferta, encargados (permisos y desempeño), «Mi plan» (renovación automática), «Mis cobros» con cuenta bancaria, «Ingresos», guardar el perfil de la tienda, aviso «Agrega al menos una foto».
- **Repartidor (prioritario):** pool de la zona, tomar, «Ya lo recogí aquí», «Salir a entregar», PIN incorrecto («Intentos restantes: 4»), «No se pudo entregar», ganancias.
- **Admin:** indicadores, panel de tickets (responder y cerrar), disputas (abre el detalle), «Reindexar búsqueda» (1172 productos), log de auditoría, categorías, verificación de identidad (fotos y datos), usuarios (buscar por nombre, reiniciar strikes).
- **Tiempo real:** socket «En línea» con sesión.

## 3. No se pudo probar

- **Todo lo que necesita un QR de pago** (back B1): checkout, «Comprar ahora», pago en sandbox, Mis compras, PIN y QR de entrega del comprador, confirmar recepción, reseñas de compras, disputas del comprador, ventas de la tienda («Marcar listo», etiqueta), destacados, cambio de plan.
- **Publicar o editar productos:** exige una foto y no subí fotos de la galería del teléfono. Los productos del seed base no tienen fotos (back B6).
- Entregar con el PIN correcto (no tenía el del comprador), repartidor **estándar** (rutas), **depósito**, **encargado**, registro, «Olvidé mi contraseña», cambio de correo o celular, 2FA, push (en «Mis datos» dice «Notificaciones en este teléfono: Sin registrar»).

## 4. Datos que cambió la prueba en el servidor

- Comprador `70000002`: nombre «Daniela Rojas **QA**» (devolverlo a «Daniela Rojas»), un chat con Textiles Oriente con un mensaje oculto (el strike ya se reinició), ticket «Otro» respondido y cerrado.
- Tienda `70000003`: una oferta del 10 % en «Jean recto azul», creada y cancelada. Renovación automática y permiso del encargado tocados y vueltos a su estado.
- Repartidor `70000006`: envío `97bf24ad…` (#JST-06B14F02, Fit Plus) tomado, recogido, en camino y con **entrega fallida**. Quedó abierta la disputa `53050db9…` (el reembolso dio 500).
- Admin: catálogo reindexado.

## 5. Sin confirmar

- En «Mis cobros», la flecha de volver no respondió una vez; el botón atrás de Android sí. En «Mapa en vivo» pasó al revés.

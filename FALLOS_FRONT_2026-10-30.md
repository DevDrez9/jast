# Jast: fallos del FRONT (segunda prueba en el celular)

**Fecha:** 30-10-2026 · **App:** `jota_store`, build de depuración en el Galaxy S10 (SM-G973F), controlada con scrcpy · **Servidor:** `https://82xmdjxm-4000.brs.devtunnels.ms` · **Cuentas:** comprador `70000002`, tienda `70000003`, repartidor `70000006`, admin `70000001`

El back está en `FALLOS_BACK_2026-10-30.md`. Lo que es de los dos lados aparece en ambos.

---

## 0. Fallos del 29-10: cómo quedaron

| # | Fallo del 29-10 | Estado |
|---|---|---|
| F1 | Dirección nueva con «+591 » | ✅ Arreglado: se guarda (la normaliza `normalizeBoPhone`) |
| F2 | Envío tomado en Historial | ✅ Arreglado: aparece en «En curso (1)» |
| F3 | Detalle del envío sin refrescar | ✅ Al **tomar** se actualiza. Al **recoger** no avanza, pero es otro fallo (ver N1) |
| F4 | Medidas por talla ilegibles | ✅ Arreglado: se leen los números y las etiquetas («Ancho de…» se corta, menor) |
| F5 | Categorías sin reintento | ⚪ El código ya reintenta (3 s, 10 s, 30 s). No se pudo forzar el fallo |
| F6 | Mapa en vivo cargando para siempre | ✅ Carga, pero tarda 15–30 s (ver back B7) y sale centrado en Cochabamba (N15) |
| F7 | «Consulta recibida» abría la verificación | ✅ Arreglado: abre «Mis reclamos» |
| F8 | UUID completo y desborde | ✅ En el repartidor y en tickets (`#8149F57D`). ❌ **Sigue en Admin › Envíos** (N2) |
| F9 | Auditoría con UUID como nombre | ✅ Arreglado: muestra el nombre o «Sistema» |
| F10 | Mensaje del checkout | ✅ Ya dice «El cobro no está disponible». Repite la frase dos veces (N7) |
| F11 | Título «Admin Dashboard» | ✅ «Panel de administración», legible |
| F12 | Departamento en Santa Cruz | ✅ Arranca en La Paz |
| F13 | «Comprar a…» | ✅ «Comprar ahora» |
| F14 | Teclado que se abre solo | ✅ No pasó en el formulario de dirección |
| F15 | Mapa de la dirección sin centrar en la zona | ❌ **Sigue** (N5) |
| F16 | Tallas desordenadas | ⚪ No se pudo comprobar (el jean tiene 30 y 32, en orden) |
| F17 | Buscar usuario por celular | ✅ Encuentra «70000002» |
| F18 | Fecha de la oferta cancelada | ✅ «Cancelada (iba hasta el 5 nov 2026)» |
| F19 | Texto crudo del mensaje oculto | ✅ «Mensaje oculto: no se permite compartir teléfonos…» |
| F20 | Salir del formulario sin confirmar | ✅ Pregunta «¿Salir sin guardar?» |

---

## 1. Fallos nuevos

| # | Prioridad | Fallo | Dónde |
|---|---|---|---|
| N1 | **Alta** | Repartidor: «Ya lo recogí aquí» solo marca **el primer pedido** de la tienda; si la tienda tiene 2 pedidos en el envío, el envío queda trabado en «Repartidor asignado» | `rider_shipment_detail_screen.dart:166` |
| N2 | Media | Admin › Envíos: UUID completo y «RIGHT OVERFLOWED BY 243 / 208 / 82 PIXELS» | `admin_shipments_screen.dart:171` |
| N3 | Media | Notificaciones: no se recarga al abrir ni tiene «deslizar para refrescar»; la «Consulta recibida» nueva no apareció hasta volver a iniciar sesión | `notification_history_screen.dart` |
| N4 | Media | «Mis ofertas» se abrió con «Sin ofertas» aunque había una cancelada; apareció recién al crear otra | `my_offers_screen.dart`, `offers_provider.dart:114` |
| N5 | Media | Mapa de la dirección: abre en el centro de La Paz (-16.5, -68.13) aunque la zona elegida es Obrajes, y acepta un pin fuera de la zona | formulario de dirección |
| N6 | Media | «Destacados de premio»: una tienda con plan **Tienda oficial** ve «Con los planes PRO y OFICIAL ganas…» y «Ver planes» | `featured_credits_screen.dart:32` |
| N7 | Baja | Checkout: el diálogo dice dos veces «El cobro no está disponible… intenta de nuevo en unos minutos» | `checkout_screen.dart:96` |
| N8 | Baja | Checkout: un producto bloqueado por **límite de ventas de la tienda** dice «Quítalos del carrito o prueba con otra dirección» | `checkout_screen.dart:430` |
| N9 | Baja | Tooltips en inglés («Back», «Open navigation menu»): falta `flutter_localizations` | `main.dart:59` |
| N10 | Baja | Admin › Usuarios: «Cargar más usuarios» aparece con un solo resultado de búsqueda | `admin_users_screen.dart:172` |
| N11 | Baja | El menú lateral muestra «Cuentas de prueba del servidor… Contraseña del seed» y cierra sesión sin confirmar (en Mi perfil sí confirma) | `app_drawer.dart:199, 211` |
| N12 | Baja | Detalle del envío (repartidor): textos del comprador («La tienda prepara **tu** pedido», «En camino a **tu** dirección»), título partido palabra por palabra, «3 productos» cuando son 2 productos (3 unidades) | detalle del envío, tarjeta |
| N13 | Baja | Celular sin formato: «+59170000002» en Mi perfil y direcciones; en la misma lista hay «70000002» y «+59170000002» | Mi perfil, Mis direcciones |
| N14 | Baja | Admin › Ticket: la descripción se muestra dos veces (subtítulo y cuerpo) | `admin_ticket_detail_screen.dart` |
| N15 | Baja | Mapa en vivo centrado en Cochabamba con el admin y el repartidor activo en La Paz; «0 repartidores en ruta» con un envío prioritario asignado | `AdminLiveMapScreen` |
| N16 | Baja | Oferta cancelada sigue mostrando el precio rebajado («Bs 225 ~~Bs 250~~») | Mis ofertas |
| N17 | Baja | Chat: el mensaje propio ocultado se dibuja a la izquierda, como si lo hubiera escrito la tienda | conversación |

### N1 · Recojo de una tienda con varios pedidos (Alta)

```dart
onPickUp: () => _say(context, notifier.pickupOrder(entry.value.first.id, rider.id), 'Recojo registrado'),
```

`entry.value` son todos los pedidos de esa tienda dentro del envío, pero solo se manda el primero. Probado con el envío `#8149F57D` (Urban Wear Tunari → Fabiola Choque, 1 × chamarra de cuero + 2 × chamarra de alpaca):

1. Primer toque: «Recojo registrado». El envío sigue `ASSIGNED`, `pickedUpAt: null`, porque el back pasa a `PICKED_UP` recién cuando **todas** las órdenes están recogidas.
2. Segundo toque: «La orden ya fue recogida o no está lista» (vuelve a mandar la misma orden).
3. El repartidor no puede salir a entregar. El envío quedó trabado.

**Arreglo:**

```dart
onPickUp: () async {
  final pending = entry.value.where((o) => o.pickedUpAt == null).toList();
  String? error;
  for (final o in pending) {
    error = await notifier.pickupOrder(o.id, rider.id);
    if (error != null) break;
  }
  // un solo aviso con el resultado
},
```

Mostrar además cada pedido con su check («1 de 2 recogidos»). Al back se le pide un recojo por tienda (back BN3).

### N2 · Admin › Envíos (Media)

`Text(s.id, style: AppTypography.mono)` dentro de un `Row` sin `Flexible`: se ve el UUID entero y la fila se desborda tres veces por tarjeta. Usar el mismo código corto que en el repartidor (`#8149F57D`) con `Flexible` y `ellipsis`.

### N3 · Notificaciones sin recargar (Media)

Creé un ticket a las 13:02. La notificación «Consulta recibida» no aparecía en la bandeja (ni al volver a entrar a la pantalla). Apareció recién al cerrar sesión y volver a entrar. La pantalla no tiene `RefreshIndicator`. **Arreglo:** pedir `GET /notifications/history` al abrir la pantalla y con deslizar para refrescar; si el socket trae una notificación nueva, agregarla a la lista.

### N4 · Mis ofertas vacía al abrir (Media)

`myOffersProvider` sale de `offersProvider`, que se carga una vez al iniciar sesión (`GET /offers/mine`). La primera vez que entré mostró «Sin ofertas»; después de crear una, aparecieron las dos (la nueva y la cancelada del 29-10). **Arreglo:** llamar a `load()` al abrir «Mis ofertas» y agregar deslizar para refrescar.

### N5 · Mapa de la dirección (Media)

Con la zona «Obrajes» elegida, el mapa abre en `-16.50000, -68.13000` (Casco Viejo) y se puede guardar el pin ahí. El repartidor iría al punto equivocado. **Arreglo:** centrar en el centro de la zona (o en sus límites, si el back los manda) y avisar si el pin queda fuera de la zona elegida.

### N6 · Destacados de premio (Media)

La pantalla muestra la invitación a cambiar de plan cuando `benefitActive == false && credits.isEmpty`, sin mirar el plan actual. Marco Quispe tiene «Tienda oficial» y ve «Con los planes PRO y OFICIAL ganas…» + «Ver planes». La causa principal es del back (BN2), pero el front debería decir «Tu plan todavía no tiene el premio activo» si el plan ya es PRO u OFICIAL.

### N7 y N8 · Mensajes del checkout (Baja)

- El back ya manda `code: "PAYMENT_PROVIDER_ERROR"`. Usar ese código, no buscar palabras en el texto, y mostrar una sola frase.
- Para un producto bloqueado porque la tienda llegó a su límite de ventas («Bijou Plus superó su límite de ventas para este periodo»), cambiar de dirección no sirve. Decir «Quítalo del carrito para pagar el resto».

### N9 · Textos en inglés (Baja)

`MaterialApp.router` no tiene `localizationsDelegates` ni `supportedLocales`. Agregar `flutter_localizations` con `GlobalMaterialLocalizations.delegate`, `GlobalWidgetsLocalizations.delegate`, `GlobalCupertinoLocalizations.delegate` y `locale: Locale('es', 'BO')`. Corrige los tooltips («Atrás», «Abrir menú») y los selectores de fecha.

### N11 · Menú lateral para la beta (Baja)

El texto con los celulares del seed y «Contraseña del seed» no debería verse en la build de testers. Mostrarlo solo en `kDebugMode` o en modo demo. Además, unificar: cerrar sesión desde el menú también debería pedir confirmación.

---

## 2. Funciona

- **Comprador:** login a la primera, carrito y «Comprar ahora» con talla, cotización (250 + 15 + 1), dirección nueva con celular, borrar dirección, chat con mensaje oculto, «Otro problema» → «Mis reclamos», notificaciones de soporte con «Ver detalle» que abre «Mis reclamos», el aviso de pago no disponible ya no culpa al producto.
- **Tienda:** cambio a «Mi tienda», medidas por talla legibles, «Agrega al menos una foto», «¿Salir sin guardar?», departamento La Paz, crear y cancelar oferta, error de destacados con mensaje claro.
- **Repartidor:** pool con código corto, tomar envío (el detalle se actualiza y muestra la dirección del comprador), «En curso (1)».
- **Admin:** panel en español, entregas fallidas = 1, usuarios por celular, auditoría con nombres, tickets con código corto, responder y cerrar ticket, reembolso con mensaje claro cuando falla la pasarela, mapa en vivo (lento).

## 3. No se pudo probar

- **Todo el dinero sigue bloqueado** (back B1): pagar, Mis compras, ventas, PIN y QR de entrega, reseñas de compras, destacados, cambio de plan, reembolsos.
- Editar o publicar productos: el seed no tiene fotos y no subí fotos personales de la galería del teléfono.
- Salir a entregar y entregar (el envío quedó trabado por N1), repartidor estándar, depósito, encargado, registro, recuperar contraseña, 2FA, push.

## 4. Datos que cambió esta prueba

- Comprador `70000002`: ticket `#40CBC9D6` («prueba QA notificaciones30»), respondido y cerrado. Una dirección «Obrajes» creada y borrada. El nombre sigue «Daniela Rojas **QA**» desde el 29-10.
- Tienda `70000003`: oferta del 10 % en «Polera oversize negra», creada y cancelada.
- Repartidor `70000006`: tomó el envío `#8149F57D` y quedó una de sus órdenes recogida. **El envío quedó en «Repartidor asignado»**; desde Admin › Envíos se puede reasignar o marcar como fallido.
- Admin: intento de reembolso total en la disputa `#5FDF176F` (falló, sigue abierta).

## 5. Nota sobre scrcpy

Al escribir con scrcpy, los dígitos llegan bien pero las letras se pierden si se envían como texto; hay que mandarlas tecla por tecla. Es del teclado del teléfono y scrcpy, no de la app.

---

## 6. Arreglado en el código el 30-10 (tarde)

Respaldo previo: `_tmp_claude/lib_antes_fix_front_2026-10-30.tgz`. El analizador de VS Code no marca errores ni advertencias.

| # | Arreglo | Archivos |
|---|---|---|
| N1 | «Ya lo recogí aquí» marca **todos** los pedidos pendientes de esa tienda (`pickupStore`), sigue si uno ya estaba recogido y muestra un check por pedido y «1 de 2 pedidos recogidos» | `orders_provider.dart`, `rider_shipment_detail_screen.dart` |
| N2 | Admin › Envíos: código corto `#8149F57D` y etiquetas en otra línea (sin desborde) | `admin_shipments_screen.dart` |
| N3 | Notificaciones: se recargan al abrir y con «deslizar para refrescar». Las de soporte (link `/support…` o tipo `SUPPORT`) salen como «Soporte», con su ícono y «Ver reclamo» | `notification_history_screen.dart`, `social_dto_mappers.dart` |
| N4 | Mis ofertas: pide `GET /offers/mine` y los productos al abrir, muestra cargando en vez de «Sin ofertas», deslizar para refrescar, y con la API no filtra por productos cargados | `my_offers_screen.dart`, `offers_provider.dart` |
| N5 / F15 | El mapa del pin abre en el centro aproximado de la zona (tabla `ZoneCenters` con las zonas conocidas de La Paz, El Alto, Santa Cruz y Cochabamba) y, si el pin queda a más de 3,5 km de la zona, pregunta «Corregir / Guardar igual» | `zone_models.dart`, `v4_providers.dart`, `addresses_screen.dart` |
| N6 | Destacados de premio: con plan PRO u OFICIAL dice «Premio todavía no activo» y lleva a «Ayuda y reclamos», no a «Ver planes» | `featured_credits_screen.dart` |
| N7 | Error de cobro: una sola frase | `checkout_screen.dart` |
| N8 | Producto bloqueado: sugiere cambiar de dirección solo si el problema es la zona | `checkout_screen.dart` |
| N9 | `flutter_localizations` + `locale: es`: tooltips y diálogos del sistema en español | `pubspec.yaml`, `main.dart` |
| N10 | Admin › Usuarios: al buscar se piden todas las páginas (máx. 10) y busca en todos; «Cargar más usuarios» solo sin filtro | `admin_users_screen.dart` |
| N11 | El menú lateral pide confirmación para cerrar sesión y las cuentas del seed solo se ven en modo demo o en depuración | `app_drawer.dart` |
| N12 | Detalle del envío: título a todo el ancho con etiquetas debajo; textos «La tienda prepara el pedido» / «En camino al comprador» para repartidor y admin; tarjeta con «3 unidades» | `rider_shipment_detail_screen.dart`, `shipment_timeline.dart`, `rider_shipment_card.dart`, `admin_shipments_screen.dart` |
| N13 | Celular con formato `+591 7000 0002` en Mi perfil, Mis datos, Mis direcciones y repartidores del admin (`formatBoPhone`) | `formatters.dart` y pantallas |
| N14 | Ticket del admin: el motivo no se repite si es igual a la descripción | `admin_ticket_detail_screen.dart` |
| N15 | Mapa en vivo: centrado en un repartidor o en el depósito de la ciudad del inicio; dice «N repartidores con ubicación» | `admin_logistics_v4_screens.dart` |
| N16 | Oferta terminada: precio normal y «en oferta fue Bs 225», sin tachado | `my_offers_screen.dart` |
| N17 | Mensaje oculto: aviso centrado, no como mensaje de la tienda | `conversation_screen.dart` |

Además:
- Después de una acción del repartidor, el detalle se pide **al final** (antes iba en paralelo con la lista y, si la lista llegaba después con datos viejos, la pantalla seguía en «1 de 2 pedidos recogidos» hasta volver a entrar). `orders_provider.dart` `_afterRiderAction`.
- Ticket del admin: el celular del contacto sale con formato (`formatPhonesIn`). La distancia del aviso del pin sale con coma («4,5 km»).

### Comprobado en el celular (build nueva, 30-10 14:20–14:33)

| # | Resultado |
|---|---|
| N1 | ✅ El envío `#8149F57D`, que estaba trabado, pasó a **Recogido**: «1 de 2 pedidos recogidos» → los dos con check y «Recogido 30 oct, 14:22». El refresco inmediato del detalle quedó arreglado después con hot reload; falta verlo con otro envío de 2 pedidos |
| N2 | ✅ Admin › Envíos: `#8149F57D Envío local · La Paz`, etiquetas debajo, sin desborde |
| N3 | ✅ «Soporte» con su ícono y «Ver reclamo»; deslizar para refrescar funciona |
| N4 / N16 | ✅ Mis ofertas abre con las 2 ofertas canceladas aunque no se haya pasado por «Mi tienda»; «Bs 250 · en oferta fue Bs 225» |
| N5 | ✅ Zona Obrajes → el mapa abre en -16.52500, -68.10500. Pin de Obrajes con zona Centro → «El punto está lejos de la zona… 4.5 km» (ahora «4,5 km») |
| N6 | ✅ «Premio todavía no activo · Tu plan Tienda oficial incluye…» |
| N9 | ✅ Tooltip «Abrir el menú de navegación» |
| N10 | ✅ Buscar «79900» trae usuarios del seed de carga (más allá de los 100 primeros) |
| N11 | ✅ «¿Cerrar sesión?» desde el menú. El texto del seed se sigue viendo porque es la build de depuración |
| N12 | ✅ Título completo, «La tienda prepara el pedido», «En camino al comprador», «3 unidades» |
| N13 | ✅ «+591 7000 0003», «+591 6975 2311» |
| N14 | ✅ El ticket muestra la descripción una sola vez |
| N15 | ✅ Mapa en vivo centrado en La Paz, «0 repartidores con ubicación · 72 rutas abiertas». El primer intento dio «Algo salió mal» porque el back tardó más de 15 s (back B7) |
| N7, N8, N17 | ⚪ No se probaron en el celular (hace falta una compra o el chat con mensaje oculto); el analizador no marca nada |

**Para el back (sigue pendiente):** mandar el centro (`lat`, `lng`) de cada zona en `GET /delivery-zones` para no depender de la tabla del front, y el tipo `SUPPORT` en las notificaciones de soporte.

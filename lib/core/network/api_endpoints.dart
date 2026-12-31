// GENERADO por tool/gen (openapi del back, 2026-10-22). No editar a mano:
// regenerar si cambia el backend.
//
// Catálogo de TODAS las operaciones del backend JOTA v4: método, ruta, si
// requiere token y si es multipart. Las APIs tipadas (`network/api/*.dart`)
// lo usan con `ApiClient.send`.

enum HttpMethod { get, post, patch, put, delete }

class ApiEndpoint {
  const ApiEndpoint(this.method, this.path, {this.requiresAuth = true, this.multipart = false});

  final HttpMethod method;
  final String path;

  /// Necesita `Authorization: Bearer <accessToken>`.
  final bool requiresAuth;

  /// El body va como `multipart/form-data`.
  final bool multipart;

  @override
  String toString() => '${method.name.toUpperCase()} $path';
}

abstract final class ApiEndpoints {
  // Videos (1.0.6). El PUT usa la URL absoluta devuelta en el ticket.
  static const videoLimits = ApiEndpoint(HttpMethod.get, '/videos/limits');
  static const adminVideos = ApiEndpoint(HttpMethod.get, '/admin/videos');
  static const adminVideoUploads = ApiEndpoint(HttpMethod.post, '/admin/videos/uploads');
  static ApiEndpoint adminVideoDelete(String id) =>
      ApiEndpoint(HttpMethod.delete, '/admin/videos/$id');
  static const videoUploads = ApiEndpoint(HttpMethod.post, '/videos/uploads');
  static ApiEndpoint chatVideoUploads(String sessionId) => ApiEndpoint(
    HttpMethod.post, '/chat/sessions/${Uri.encodeComponent(sessionId)}/videos/uploads',
  );
  static ApiEndpoint videoUploadContent(String uploadUrl) =>
      ApiEndpoint(HttpMethod.put, uploadUrl);
  static const videosMine = ApiEndpoint(HttpMethod.get, '/videos/mine');
  static ApiEndpoint videoComments(String id, {bool create = false}) => ApiEndpoint(
    create ? HttpMethod.post : HttpMethod.get,
    '/videos/${Uri.encodeComponent(id)}/comments',
    requiresAuth: create,
  );
  static ApiEndpoint videoCommentDelete(String id, String commentId) => ApiEndpoint(
    HttpMethod.delete,
    '/videos/${Uri.encodeComponent(id)}/comments/${Uri.encodeComponent(commentId)}',
  );
  static ApiEndpoint userFollow(String id, bool following) => ApiEndpoint(
    following ? HttpMethod.post : HttpMethod.delete,
    '/users/${Uri.encodeComponent(id)}/follow',
  );
  static ApiEndpoint videoAuthor(String userId) => ApiEndpoint(
    HttpMethod.get,
    '/videos/authors/${Uri.encodeComponent(userId)}',
    requiresAuth: false,
  );
  static ApiEndpoint videoAuthorVideos(String userId) => ApiEndpoint(
    HttpMethod.get,
    '/videos/authors/${Uri.encodeComponent(userId)}/videos',
    requiresAuth: false,
  );
  static ApiEndpoint videoDetail(String id) =>
      ApiEndpoint(HttpMethod.get, '/videos/${Uri.encodeComponent(id)}', requiresAuth: false);
  static ApiEndpoint storeVideos(String sellerId) => ApiEndpoint(
    HttpMethod.get, '/stores/${Uri.encodeComponent(sellerId)}/videos', requiresAuth: false,
  );
  static ApiEndpoint videoDelete(String id) =>
      ApiEndpoint(HttpMethod.delete, '/videos/${Uri.encodeComponent(id)}');
  static ApiEndpoint videoView(String id) =>
      ApiEndpoint(HttpMethod.post, '/videos/${Uri.encodeComponent(id)}/view', requiresAuth: false);
  static ApiEndpoint videoLike(String id) =>
      ApiEndpoint(HttpMethod.post, '/videos/${Uri.encodeComponent(id)}/like');
  static ApiEndpoint videoUnlike(String id) =>
      ApiEndpoint(HttpMethod.delete, '/videos/${Uri.encodeComponent(id)}/like');
  static ApiEndpoint videoShare(String id) =>
      ApiEndpoint(HttpMethod.post, '/videos/${Uri.encodeComponent(id)}/share', requiresAuth: false);
  static ApiEndpoint videoSharePage(String id) =>
      ApiEndpoint(HttpMethod.get, '/v/${Uri.encodeComponent(id)}', requiresAuth: false);
  static const feed = ApiEndpoint(HttpMethod.get, '/feed', requiresAuth: false);

  // ── Addresses ─────────────────────────────────────────────────────────
  /// GET /users/me/addresses — Mis direcciones de entrega
  static const addressesList = ApiEndpoint(HttpMethod.get, '/users/me/addresses');
  /// POST /users/me/addresses — Agregar dirección de entrega
  static const addressesCreate = ApiEndpoint(HttpMethod.post, '/users/me/addresses');
  /// PATCH /users/me/addresses/{id} — Editar dirección
  static ApiEndpoint addressesUpdate(String id) => ApiEndpoint(HttpMethod.patch, '/users/me/addresses/$id');
  /// DELETE /users/me/addresses/{id} — Eliminar dirección
  static ApiEndpoint addressesRemove(String id) => ApiEndpoint(HttpMethod.delete, '/users/me/addresses/$id');
  // ── Favorites ─────────────────────────────────────────────────────────
  /// GET /users/me/favorites — Mis favoritos
  static const favoritesList = ApiEndpoint(HttpMethod.get, '/users/me/favorites');
  /// POST /users/me/favorites — Agregar un producto a favoritos
  static const favoritesAdd = ApiEndpoint(HttpMethod.post, '/users/me/favorites');
  /// GET /users/me/favorites/ids — Ids de mis productos favoritos (para pintar los corazones)
  static const favoritesIds = ApiEndpoint(HttpMethod.get, '/users/me/favorites/ids');
  /// POST /users/me/favorites/sync — Subir los favoritos guardados en el teléfono
  static const favoritesSync = ApiEndpoint(HttpMethod.post, '/users/me/favorites/sync');
  /// DELETE /users/me/favorites/{productId} — Quitar un producto de favoritos
  static ApiEndpoint favoritesRemove(String productId) => ApiEndpoint(HttpMethod.delete, '/users/me/favorites/$productId');
  // ── Devices ───────────────────────────────────────────────────────────
  /// POST /users/me/devices — Registrar el token push (FCM) de este dispositivo
  static const devicesRegister = ApiEndpoint(HttpMethod.post, '/users/me/devices');
  /// GET /users/me/devices — Mis dispositivos registrados para push
  static const devicesList = ApiEndpoint(HttpMethod.get, '/users/me/devices');
  /// DELETE /users/me/devices/{token} — Quitar el token push de este dispositivo (cerrar sesión)
  static ApiEndpoint devicesRemove(String token) => ApiEndpoint(HttpMethod.delete, '/users/me/devices/$token');
  // ── Users ─────────────────────────────────────────────────────────────
  /// GET /users/me — Mi perfil
  static const usersGetMe = ApiEndpoint(HttpMethod.get, '/users/me');
  static const usersGetBlocks = ApiEndpoint(HttpMethod.get, '/users/me/blocks');
  static ApiEndpoint usersBlock(String id) =>
      ApiEndpoint(HttpMethod.post, '/users/${Uri.encodeComponent(id)}/block');
  static ApiEndpoint usersUnblock(String id) =>
      ApiEndpoint(HttpMethod.delete, '/users/${Uri.encodeComponent(id)}/block');
  /// PATCH /users/me — Editar mi perfil (nombre, foto y preferencias)
  static const usersUpdateMe = ApiEndpoint(HttpMethod.patch, '/users/me');
  /// POST /users/upgrade-to-seller — Convertirme en vendedor (crea mi tienda)
  static const usersUpgradeToSeller = ApiEndpoint(HttpMethod.post, '/users/upgrade-to-seller');
  /// POST /users/export-data — Exportar mis datos personales (GDPR)
  static const usersExportData = ApiEndpoint(HttpMethod.post, '/users/export-data');
  /// POST /users/delete-account — Eliminar mi cuenta (soft delete, GDPR)
  static const usersDeleteAccount = ApiEndpoint(HttpMethod.post, '/users/delete-account');
  // ── Auth ──────────────────────────────────────────────────────────────
  /// POST /auth/register — Registrar usuario (comprador, o comprador + vendedor si envía ci)
  static const authRegister = ApiEndpoint(HttpMethod.post, '/auth/register', requiresAuth: false);
  /// POST /auth/login — Iniciar sesión con celular + contraseña
  static const authLogin = ApiEndpoint(HttpMethod.post, '/auth/login', requiresAuth: false);
  /// POST /auth/kyc/upload — Subir foto del carnet para KYC (vendedor)
  static const authUploadKyc = ApiEndpoint(HttpMethod.post, '/auth/kyc/upload', multipart: true);
  /// POST /auth/2fa/generate — Generar secreto 2FA y QR (vendedor)
  static const authGenerate2FA = ApiEndpoint(HttpMethod.post, '/auth/2fa/generate');
  /// POST /auth/2fa/enable — Activar 2FA confirmando un código (vendedor)
  static const authEnable2FA = ApiEndpoint(HttpMethod.post, '/auth/2fa/enable');
  /// POST /auth/2fa/disable — Desactivar 2FA (vendedor)
  static const authDisable2FA = ApiEndpoint(HttpMethod.post, '/auth/2fa/disable');
  /// POST /auth/2fa/verify — Completar el login con el código 2FA
  static const authVerify2FA = ApiEndpoint(HttpMethod.post, '/auth/2fa/verify');
  /// POST /auth/forgot-password — Solicitar email de recuperación de contraseña (enlace + código de 6 dígitos)
  static const authForgotPassword = ApiEndpoint(HttpMethod.post, '/auth/forgot-password', requiresAuth: false);
  /// POST /auth/change-password — Cambiar mi contraseña (con sesión iniciada)
  static const authChangePassword = ApiEndpoint(HttpMethod.post, '/auth/change-password');
  /// POST /auth/reset-password — Restablecer contraseña (token del enlace o correo + código)
  static const authResetPassword = ApiEndpoint(HttpMethod.post, '/auth/reset-password', requiresAuth: false);
  // ── ContactChange ─────────────────────────────────────────────────────
  /// POST /users/me/contact-change — Pedir el cambio de correo o celular (envía un código de 6 dígitos)
  static const contactChangeRequest = ApiEndpoint(HttpMethod.post, '/users/me/contact-change');
  /// POST /users/me/contact-change/cancel — Cancelar el cambio pendiente.
  static const contactChangeCancel = ApiEndpoint(HttpMethod.post, '/users/me/contact-change/cancel');
  /// POST /users/me/contact-change/{changeId}/confirm — Confirmar el cambio de correo o celular con el código
  static ApiEndpoint contactChangeConfirm(String changeId) => ApiEndpoint(HttpMethod.post, '/users/me/contact-change/$changeId/confirm');
  // ── Storage ───────────────────────────────────────────────────────────
  /// POST /storage/upload — Subir un archivo
  static const storageUploadFile = ApiEndpoint(HttpMethod.post, '/storage/upload', multipart: true);
  /// POST /storage/upload-multiple — Subir hasta 5 archivos
  static const storageUploadMultipleFiles = ApiEndpoint(HttpMethod.post, '/storage/upload-multiple', multipart: true);
  // ── Categories ────────────────────────────────────────────────────────
  /// GET /categories — Listar categorías con sus subcategorías
  static const categoriesFindAll = ApiEndpoint(HttpMethod.get, '/categories', requiresAuth: false);
  /// POST /categories — Crear categoría
  static const categoriesCreateCategory = ApiEndpoint(HttpMethod.post, '/categories');
  /// POST /categories/{id}/subcategories — Crear subcategoría dentro de una categoría
  static ApiEndpoint categoriesCreateSubcategory(String id) => ApiEndpoint(HttpMethod.post, '/categories/$id/subcategories');
  /// PATCH /categories/{id} — Editar categoría (nombre y/o imagen)
  static ApiEndpoint categoriesUpdateCategory(String id) => ApiEndpoint(HttpMethod.patch, '/categories/$id');
  /// DELETE /categories/{id} — Eliminar categoría (soft delete)
  static ApiEndpoint categoriesDeleteCategory(String id) => ApiEndpoint(HttpMethod.delete, '/categories/$id');
  /// GET /categories/subcategories/{id}/measurement-fields — Medidas de ropa que pide una subcategoría
  static ApiEndpoint categoriesGetMeasurementFields(String id) => ApiEndpoint(HttpMethod.get, '/categories/subcategories/$id/measurement-fields', requiresAuth: false);
  /// PATCH /categories/subcategories/{id} — Editar subcategoría (nombre, imagen y/o medidas requeridas)
  static ApiEndpoint categoriesUpdateSubcategory(String id) => ApiEndpoint(HttpMethod.patch, '/categories/subcategories/$id');
  /// DELETE /categories/subcategories/{id} — Eliminar subcategoría (soft delete)
  static ApiEndpoint categoriesDeleteSubcategory(String id) => ApiEndpoint(HttpMethod.delete, '/categories/subcategories/$id');
  // ── Staff ─────────────────────────────────────────────────────────────
  /// GET /stores/staff/me/metrics — Mis métricas de respuesta (encargado)
  static const staffMyMetrics = ApiEndpoint(HttpMethod.get, '/stores/staff/me/metrics');
  /// GET /stores/staff/metrics — Eficiencia de los encargados: mensajes respondidos por hora
  static const staffMetrics = ApiEndpoint(HttpMethod.get, '/stores/staff/metrics');
  /// GET /stores/staff — Listar encargados de mi tienda
  static const staffList = ApiEndpoint(HttpMethod.get, '/stores/staff');
  /// POST /stores/staff — Agregar encargado (máximo 4 activos)
  static const staffCreate = ApiEndpoint(HttpMethod.post, '/stores/staff');
  /// PATCH /stores/staff/{id} — Activar/desactivar encargado o cambiar permisos
  static ApiEndpoint staffUpdate(String id) => ApiEndpoint(HttpMethod.patch, '/stores/staff/$id');
  /// DELETE /stores/staff/{id} — Quitar encargado
  static ApiEndpoint staffRemove(String id) => ApiEndpoint(HttpMethod.delete, '/stores/staff/$id');
  // ── Stores ────────────────────────────────────────────────────────────
  /// GET /stores/me/earnings — Ingresos y ganancia real de mi tienda (solo el dueño)
  static const storesGetEarnings = ApiEndpoint(HttpMethod.get, '/stores/me/earnings');
  /// GET /stores/top-rated — Ranking de tiendas mejor calificadas (por ciudad o nacional)
  static const storesGetTopRatedStores = ApiEndpoint(HttpMethod.get, '/stores/top-rated', requiresAuth: false);
  static const storesSearchStores = ApiEndpoint(HttpMethod.get, '/stores/search', requiresAuth: false);
  /// PATCH /stores/bank-details — Configurar / actualizar mi cuenta bancaria
  static const storesUpdateBankDetails = ApiEndpoint(HttpMethod.patch, '/stores/bank-details');
  /// GET /stores/bank-details — Ver mi cuenta bancaria (enmascarada)
  static const storesGetBankDetails = ApiEndpoint(HttpMethod.get, '/stores/bank-details');
  /// GET /stores/subscription/plans — Planes de suscripción disponibles (alias de GET /plans)
  static const storesGetSubscriptionPlans = ApiEndpoint(HttpMethod.get, '/stores/subscription/plans', requiresAuth: false);
  /// PATCH /stores/profile — Editar el perfil público de mi tienda
  static const storesUpdateStoreProfile = ApiEndpoint(HttpMethod.patch, '/stores/profile');
  static const storesWall = ApiEndpoint(HttpMethod.get, '/stores/wall', requiresAuth: false);
  static const storesMap = ApiEndpoint(HttpMethod.get, '/stores/map', requiresAuth: false);
  /// GET /stores/{sellerId}/catalog — Catálogo de una tienda por fecha de publicación
  static ApiEndpoint storesGetCatalog(String sellerId) => ApiEndpoint(HttpMethod.get, '/stores/$sellerId/catalog', requiresAuth: false);
  /// GET /stores/{sellerId} — Perfil público de una tienda
  static ApiEndpoint storesGetPublicStore(String sellerId) => ApiEndpoint(HttpMethod.get, '/stores/$sellerId', requiresAuth: false);
  // ── Payments ──────────────────────────────────────────────────────────
  /// GET /payments/my-payouts — Mis liquidaciones (payouts)
  static const paymentsGetSellerPayouts = ApiEndpoint(HttpMethod.get, '/payments/my-payouts');
  // ── Products ──────────────────────────────────────────────────────────
  /// GET /products — Buscar / listar productos del catálogo
  static const productsSearchProducts = ApiEndpoint(HttpMethod.get, '/products', requiresAuth: false);
  /// POST /products — Publicar un producto
  static const productsCreateProduct = ApiEndpoint(HttpMethod.post, '/products');
  /// GET /products/mine — Mis productos (todos los estados)
  static const productsGetMyProducts = ApiEndpoint(HttpMethod.get, '/products/mine');
  /// GET /products/{id} — Detalle de un producto
  static ApiEndpoint productsGetProductById(String id) => ApiEndpoint(HttpMethod.get, '/products/$id', requiresAuth: false);
  /// PATCH /products/{id} — Editar mi producto
  static ApiEndpoint productsUpdateProduct(String id) => ApiEndpoint(HttpMethod.patch, '/products/$id');
  /// DELETE /products/{id} — Eliminar mi producto
  static ApiEndpoint productsDeleteProduct(String id) => ApiEndpoint(HttpMethod.delete, '/products/$id');
  /// POST /products/reindex — Reindexar el catálogo en MeiliSearch
  static const productsReindexAllProducts = ApiEndpoint(HttpMethod.post, '/products/reindex');
  /// PATCH /products/{id}/status — Pausar o reactivar mi producto
  static ApiEndpoint productsUpdateStatus(String id) => ApiEndpoint(HttpMethod.patch, '/products/$id/status');
  // ── Offers ────────────────────────────────────────────────────────────
  /// POST /offers — Crear oferta sobre mi producto
  static const offersCreateOffer = ApiEndpoint(HttpMethod.post, '/offers');
  /// GET /offers/product/{id} — Oferta activa de un producto
  static ApiEndpoint offersGetActiveOffer(String id) => ApiEndpoint(HttpMethod.get, '/offers/product/$id', requiresAuth: false);
  /// GET /offers/mine — Listar mis ofertas (todas, cualquier estado)
  static const offersGetMyOffers = ApiEndpoint(HttpMethod.get, '/offers/mine');
  /// PATCH /offers/{id}/cancel — Cancelar mi oferta
  static ApiEndpoint offersCancelOffer(String id) => ApiEndpoint(HttpMethod.patch, '/offers/$id/cancel');
  // ── Orders ────────────────────────────────────────────────────────────
  /// POST /orders — Comprar ahora: crear orden + QR de pago (producto + envío)
  static const ordersCreateOrder = ApiEndpoint(HttpMethod.post, '/orders');
  /// POST /orders/quote — Cotizar "comprar ahora" (producto + envío) antes de generar el QR
  static const ordersQuoteOrder = ApiEndpoint(HttpMethod.post, '/orders/quote');
  /// GET /orders/my-purchases — Mis compras
  static const ordersGetPurchases = ApiEndpoint(HttpMethod.get, '/orders/my-purchases');
  /// GET /orders/my-sales — Mis ventas
  static const ordersGetSales = ApiEndpoint(HttpMethod.get, '/orders/my-sales');
  /// GET /orders/{id} — Detalle de una orden
  static ApiEndpoint ordersGetOrderById(String id) => ApiEndpoint(HttpMethod.get, '/orders/$id');
  /// POST /orders/webhook/payment — [Server-to-server] Webhook de la pasarela de pagos
  static const ordersHandlePaymentWebhook = ApiEndpoint(HttpMethod.post, '/orders/webhook/payment', requiresAuth: false);
  /// PATCH /orders/{id}/ready — Marcar pedido como listo para que el repartidor lo recoja
  static ApiEndpoint ordersMarkReady(String id) => ApiEndpoint(HttpMethod.patch, '/orders/$id/ready');
  /// GET /orders/{id}/delivery-code — PIN de entrega (comprador)
  static ApiEndpoint ordersGetDeliveryCode(String id) => ApiEndpoint(HttpMethod.get, '/orders/$id/delivery-code');
  /// POST /orders/{id}/cancel — Cancelar una orden que todavía no pagué
  static ApiEndpoint ordersCancelOrder(String id) => ApiEndpoint(HttpMethod.post, '/orders/$id/cancel');
  /// POST /orders/{id}/confirm-receipt — Confirmar que recibí el pedido (comprador)
  static ApiEndpoint ordersConfirmReceipt(String id) => ApiEndpoint(HttpMethod.post, '/orders/$id/confirm-receipt');
  /// POST /orders/{id}/dispute — Abrir disputa sobre mi compra
  static ApiEndpoint ordersDisputeOrder(String id) => ApiEndpoint(HttpMethod.post, '/orders/$id/dispute');
  // ── PaymentIntents ────────────────────────────────────────────────────
  /// GET /payment-intents/me/last-expired — Mi último QR vencido (compra o destacado)
  static const paymentIntentsLastExpired = ApiEndpoint(HttpMethod.get, '/payment-intents/me/last-expired');
  /// GET /payment-intents/{id} — Ver un checkout completo por su QR (pago, envíos y órdenes)
  static ApiEndpoint paymentIntentsDetail(String id) => ApiEndpoint(HttpMethod.get, '/payment-intents/$id');
  /// POST /payment-intents/{id}/report-payment — Reportar que pagué un QR que ya venció
  static ApiEndpoint paymentIntentsReport(String id) => ApiEndpoint(HttpMethod.post, '/payment-intents/$id/report-payment');
  // ── AdminPaymentIntents ───────────────────────────────────────────────
  /// GET /admin/payment-intents/{id} — Detalle de un pago (QR) para verificarlo
  static ApiEndpoint adminPaymentIntentsDetail(String id) => ApiEndpoint(HttpMethod.get, '/admin/payment-intents/$id');
  /// POST /admin/payment-intents/{id}/verify — Verificación manual: el pago SÍ entró en la pasarela
  static ApiEndpoint adminPaymentIntentsVerify(String id) => ApiEndpoint(HttpMethod.post, '/admin/payment-intents/$id/verify');
  /// POST /admin/payment-intents/{id}/reject-report — Rechazar el reporte: el pago NO está en la pasarela
  static ApiEndpoint adminPaymentIntentsReject(String id) => ApiEndpoint(HttpMethod.post, '/admin/payment-intents/$id/reject-report');
  // ── Notifications ─────────────────────────────────────────────────────
  /// GET /notifications — Mis notificaciones NO leídas (paginado)
  static const notificationsGetUnread = ApiEndpoint(HttpMethod.get, '/notifications');
  /// GET /notifications/history — Historial completo de notificaciones (leídas y no leídas)
  static const notificationsGetHistory = ApiEndpoint(HttpMethod.get, '/notifications/history');
  /// PATCH /notifications/read-all — Marcar todas como leídas
  static const notificationsMarkAllAsRead = ApiEndpoint(HttpMethod.patch, '/notifications/read-all');
  /// PATCH /notifications/{id}/read — Marcar una notificación como leída
  static ApiEndpoint notificationsMarkAsRead(String id) => ApiEndpoint(HttpMethod.patch, '/notifications/$id/read');
  // ── Chat ──────────────────────────────────────────────────────────────
  /// POST /chat/sessions — Abrir (o recuperar) un chat: comprador por producto, o tienda por orden
  static const chatCreateSession = ApiEndpoint(HttpMethod.post, '/chat/sessions');
  /// GET /chat/sessions — Listar mis conversaciones
  static const chatGetMySessions = ApiEndpoint(HttpMethod.get, '/chat/sessions');
  static ApiEndpoint chatGetSession(String sessionId) =>
      ApiEndpoint(HttpMethod.get, '/chat/sessions/$sessionId');
  /// GET /chat/sessions/counts — Contadores de conversaciones por etapa (badges de pestañas)
  static const chatGetMySessionCounts = ApiEndpoint(HttpMethod.get, '/chat/sessions/counts');
  /// GET /chat/unread-count — Total de mensajes no leídos (badge)
  static const chatGetUnread = ApiEndpoint(HttpMethod.get, '/chat/unread-count');
  /// POST /chat/sessions/{sessionId}/read — Marcar una conversación como leída
  static ApiEndpoint chatMarkRead(String sessionId) => ApiEndpoint(HttpMethod.post, '/chat/sessions/$sessionId/read');
  static const _liveWords = '/stores/me/live-blocked-words';
  static const getLiveWords = ApiEndpoint(HttpMethod.get, _liveWords);
  static const putLiveWords = ApiEndpoint(HttpMethod.put, _liveWords);

  static const _storePaymentQrPath = '/stores/me/payment-qr';
  static const storePaymentQr = ApiEndpoint(HttpMethod.get, _storePaymentQrPath);
  static const updateStorePaymentQr = ApiEndpoint(HttpMethod.put, _storePaymentQrPath);
  static const deleteStorePaymentQr = ApiEndpoint(HttpMethod.delete, _storePaymentQrPath);

  static ApiEndpoint chatPaymentProof(String sessionId) =>
      ApiEndpoint(HttpMethod.post, '/chat/sessions/$sessionId/payment-proof');

  static ApiEndpoint chatPaymentQr(String sessionId) =>
      ApiEndpoint(HttpMethod.post, '/chat/sessions/$sessionId/payment-qr');
  static ApiEndpoint chatMarkPaid(String sessionId) =>
      ApiEndpoint(HttpMethod.post, '/chat/sessions/$sessionId/mark-paid');

  /// POST /chat/sessions/{sessionId}/messages — Enviar un mensaje por REST (respaldo del socket)
  static ApiEndpoint chatSendMessage(String sessionId) => ApiEndpoint(HttpMethod.post, '/chat/sessions/$sessionId/messages');
  /// GET /chat/sessions/{sessionId}/messages — Historial de mensajes de una conversación
  static ApiEndpoint chatGetSessionMessages(String sessionId) => ApiEndpoint(HttpMethod.get, '/chat/sessions/$sessionId/messages');
  // ── RiderRuns ─────────────────────────────────────────────────────────
  /// GET /delivery/runs — Mis rutas (activas; ?all=true incluye terminadas)
  static const riderRunsMine = ApiEndpoint(HttpMethod.get, '/delivery/runs');
  /// GET /delivery/runs/{id} — Detalle de mi ruta (paradas en orden, ETA, geometría)
  static ApiEndpoint riderRunsDetail(String id) => ApiEndpoint(HttpMethod.get, '/delivery/runs/$id');
  /// POST /delivery/runs/{id}/start — Iniciar la ruta
  static ApiEndpoint riderRunsStart(String id) => ApiEndpoint(HttpMethod.post, '/delivery/runs/$id/start');
  /// POST /delivery/runs/{id}/stops/{stopId}/arrived — Botón "Llegué" (si el GPS falla): avisa a la tienda o al comprador
  static ApiEndpoint riderRunsArrived(String id, String stopId) => ApiEndpoint(HttpMethod.post, '/delivery/runs/$id/stops/$stopId/arrived');
  /// POST /delivery/runs/{id}/stops/{stopId}/fail — Recojo fallido en una tienda
  static ApiEndpoint riderRunsFailStop(String id, String stopId) => ApiEndpoint(HttpMethod.post, '/delivery/runs/$id/stops/$stopId/fail');
  /// POST /delivery/location — Enviar mi ubicación (respaldo HTTP / lote sin señal; 05-11-2026: también en turno sin ruta)
  static const riderRunsLocation = ApiEndpoint(HttpMethod.post, '/delivery/location');
  // ── Delivery ──────────────────────────────────────────────────────────
  /// GET /delivery/me/earnings — Mis ganancias / actividad como repartidor
  static const deliveryMyEarnings = ApiEndpoint(HttpMethod.get, '/delivery/me/earnings');
  /// GET /delivery/shipments — Mis envíos asignados
  static const deliveryMine = ApiEndpoint(HttpMethod.get, '/delivery/shipments');
  /// GET /delivery/shipments/{id} — Detalle de un envío asignado
  static ApiEndpoint deliveryDetail(String id) => ApiEndpoint(HttpMethod.get, '/delivery/shipments/$id');
  /// POST /delivery/orders/{orderId}/pickup — Marcar una orden como recogida en su tienda
  static ApiEndpoint deliveryPickup(String orderId) => ApiEndpoint(HttpMethod.post, '/delivery/orders/$orderId/pickup');
  /// POST /delivery/shipments/{id}/start — Envío local: salir rumbo al comprador (PICKED_UP → IN_TRANSIT)
  static ApiEndpoint deliveryStart(String id) => ApiEndpoint(HttpMethod.post, '/delivery/shipments/$id/start');
  /// POST /delivery/shipments/{id}/dispatch — Envío interciudad: entregar al transporte (PICKED_UP → WITH_CARRIER)
  static ApiEndpoint deliveryDispatch(String id) => ApiEndpoint(HttpMethod.post, '/delivery/shipments/$id/dispatch');
  /// POST /delivery/shipments/{id}/deliver — Confirmar la entrega con el PIN del comprador
  static ApiEndpoint deliveryDeliver(String id) => ApiEndpoint(HttpMethod.post, '/delivery/shipments/$id/deliver');
  /// POST /delivery/shipments/{id}/fail — Reportar entrega fallida
  static ApiEndpoint deliveryFail(String id) => ApiEndpoint(HttpMethod.post, '/delivery/shipments/$id/fail');
  // ── DeliveryShifts (05-11-2026) ───────────────────────────────────────
  /// GET /admin/delivery/shifts — Horario (lista de turnos)
  static const adminShiftsList = ApiEndpoint(HttpMethod.get, '/admin/delivery/shifts');
  /// GET /admin/delivery/shifts/{id} — Detalle de un turno
  static ApiEndpoint adminShiftsDetail(String id) => ApiEndpoint(HttpMethod.get, '/admin/delivery/shifts/$id');
  /// POST /admin/delivery/shifts — Crear turno
  static const adminShiftsCreate = ApiEndpoint(HttpMethod.post, '/admin/delivery/shifts');
  /// PATCH /admin/delivery/shifts/{id} — Cambiar días, horas, zona, nombre o activar/desactivar
  static ApiEndpoint adminShiftsUpdate(String id) => ApiEndpoint(HttpMethod.patch, '/admin/delivery/shifts/$id');
  /// PUT /admin/delivery/shifts/{id}/riders — Repartidores del turno (reemplaza la lista)
  static ApiEndpoint adminShiftsSetRiders(String id) => ApiEndpoint(HttpMethod.put, '/admin/delivery/shifts/$id/riders');
  /// POST /admin/delivery/shifts/{id}/generate — «Generar ahora» las rutas del turno (PICKUP/DELIVERY)
  static ApiEndpoint adminShiftsGenerate(String id) => ApiEndpoint(HttpMethod.post, '/admin/delivery/shifts/$id/generate');
  /// DELETE /admin/delivery/shifts/{id} — Eliminar turno (las rutas ya generadas siguen)
  static ApiEndpoint adminShiftsRemove(String id) => ApiEndpoint(HttpMethod.delete, '/admin/delivery/shifts/$id');
  /// GET /delivery/me/shifts — Mis turnos (repartidor): en turno, actual y próximos
  static const deliveryMyShifts = ApiEndpoint(HttpMethod.get, '/delivery/me/shifts');
  // ── DeliveryAdmin ─────────────────────────────────────────────────────
  /// POST /admin/delivery/riders — Crear cuenta de repartidor (verificada)
  static const deliveryAdminCreateRider = ApiEndpoint(HttpMethod.post, '/admin/delivery/riders');
  /// GET /admin/delivery/riders — Listar repartidores
  static const deliveryAdminListRiders = ApiEndpoint(HttpMethod.get, '/admin/delivery/riders');
  /// PATCH /admin/delivery/riders/{id} — Verificar / activar / editar repartidor
  static ApiEndpoint deliveryAdminUpdateRider(String id) => ApiEndpoint(HttpMethod.patch, '/admin/delivery/riders/$id');
  /// GET /admin/delivery/rates — Tarifas fijas de delivery
  static const deliveryAdminListRates = ApiEndpoint(HttpMethod.get, '/admin/delivery/rates');
  /// POST /admin/delivery/rates — Crear o actualizar tarifa fija de delivery
  static const deliveryAdminUpsertRate = ApiEndpoint(HttpMethod.post, '/admin/delivery/rates');
  /// DELETE /admin/delivery/rates/{id} — Eliminar tarifa de delivery
  static ApiEndpoint deliveryAdminDeleteRate(String id) => ApiEndpoint(HttpMethod.delete, '/admin/delivery/rates/$id');
  /// GET /admin/delivery/intercity-rates — Recargos interciudad
  static const deliveryAdminListIntercity = ApiEndpoint(HttpMethod.get, '/admin/delivery/intercity-rates');
  /// POST /admin/delivery/intercity-rates — Crear o actualizar recargo interciudad (envío + delivery extra)
  static const deliveryAdminUpsertIntercity = ApiEndpoint(HttpMethod.post, '/admin/delivery/intercity-rates');
  /// DELETE /admin/delivery/intercity-rates/{id} — Eliminar recargo interciudad
  static ApiEndpoint deliveryAdminDeleteIntercity(String id) => ApiEndpoint(HttpMethod.delete, '/admin/delivery/intercity-rates/$id');
  /// GET /admin/delivery/shipments — Listar envíos
  static const deliveryAdminListShipments = ApiEndpoint(HttpMethod.get, '/admin/delivery/shipments');
  /// PATCH /admin/delivery/shipments/{id}/assign — Asignar / reasignar repartidor
  static ApiEndpoint deliveryAdminAssign(String id) => ApiEndpoint(HttpMethod.patch, '/admin/delivery/shipments/$id/assign');
  /// POST /admin/delivery/shipments/{id}/arrived — Interciudad: llegó a la ciudad destino (WITH_CARRIER → AT_DEST_CITY)
  static ApiEndpoint deliveryAdminArrived(String id) => ApiEndpoint(HttpMethod.post, '/admin/delivery/shipments/$id/arrived');
  /// POST /admin/delivery/shipments/{id}/fail — Marcar envío como fallido
  static ApiEndpoint deliveryAdminFail(String id) => ApiEndpoint(HttpMethod.post, '/admin/delivery/shipments/$id/fail');
  /// POST /admin/delivery/shipments/{id}/retry — Reintentar entrega tras una falla
  static ApiEndpoint deliveryAdminRetry(String id) => ApiEndpoint(HttpMethod.post, '/admin/delivery/shipments/$id/retry');
  /// POST /admin/delivery/shipments/{id}/return — Devolver envío a la tienda tras una falla
  static ApiEndpoint deliveryAdminReturnToStore(String id) => ApiEndpoint(HttpMethod.post, '/admin/delivery/shipments/$id/return');
  /// GET /admin/delivery/report — Reporte de entregas por repartidor (para liquidar fuera de la app)
  static const deliveryAdminReport = ApiEndpoint(HttpMethod.get, '/admin/delivery/report');
  // ── Handoff ───────────────────────────────────────────────────────────
  /// POST /handoffs/scan — Escanear un QR de custodia
  static const handoffScan = ApiEndpoint(HttpMethod.post, '/handoffs/scan');
  /// GET /orders/{orderId}/label — Etiqueta QR del paquete (para imprimir)
  static ApiEndpoint handoffLabel(String orderId) => ApiEndpoint(HttpMethod.get, '/orders/$orderId/label');
  /// GET /orders/{orderId}/delivery-qr — Mi QR de entrega (comprador)
  static ApiEndpoint handoffDeliveryQr(String orderId) => ApiEndpoint(HttpMethod.get, '/orders/$orderId/delivery-qr');
  /// GET /shipments/{id}/tracking — Rastreo de un envío
  static ApiEndpoint handoffTrackingOf(String id) => ApiEndpoint(HttpMethod.get, '/shipments/$id/tracking');
  /// GET /shipments/{id}/custody — Historial de custodia del envío
  static ApiEndpoint handoffCustodyOf(String id) => ApiEndpoint(HttpMethod.get, '/shipments/$id/custody');
  // ── MapsConfig ────────────────────────────────────────────────────────
  static const appConfig = ApiEndpoint(HttpMethod.get, '/config', requiresAuth: false);

  /// GET /config/maps — Configuración de mapas para el front
  static const mapsConfigMaps = ApiEndpoint(HttpMethod.get, '/config/maps', requiresAuth: false);
  // ── WarehouseOperator ─────────────────────────────────────────────────
  /// GET /warehouse/me — Mi depósito
  static const warehouseOperatorMe = ApiEndpoint(HttpMethod.get, '/warehouse/me');
  /// GET /warehouse/inventory — Inventario por estante (envío) y próximo paso
  static const warehouseOperatorInventory = ApiEndpoint(HttpMethod.get, '/warehouse/inventory');
  /// GET /warehouse/discrepancies — Faltantes: recogidos que no llegaron y transportes atrasados
  static const warehouseOperatorDiscrepancies = ApiEndpoint(HttpMethod.get, '/warehouse/discrepancies');
  /// POST /warehouse/receive — Recepción manual de un paquete (sin QR)
  static const warehouseOperatorReceive = ApiEndpoint(HttpMethod.post, '/warehouse/receive');
  /// POST /warehouse/shipments/{id}/dispatch — Despachar al transporte interciudad
  static ApiEndpoint warehouseOperatorDispatch(String id) => ApiEndpoint(HttpMethod.post, '/warehouse/shipments/$id/dispatch');
  /// POST /warehouse/runs/generate — Generar rutas ahora (por zona)
  static const warehouseOperatorGenerate = ApiEndpoint(HttpMethod.post, '/warehouse/runs/generate');
  /// GET /warehouse/runs — Rutas del depósito
  static const warehouseOperatorRunsOf = ApiEndpoint(HttpMethod.get, '/warehouse/runs');
  // ── AdminLogistics ────────────────────────────────────────────────────
  /// GET /admin/warehouses — Depósitos
  static const adminLogisticsList = ApiEndpoint(HttpMethod.get, '/admin/warehouses');
  /// POST /admin/warehouses — Crear depósito
  static const adminLogisticsCreate = ApiEndpoint(HttpMethod.post, '/admin/warehouses');
  /// GET /admin/warehouses/{id} — Detalle de un depósito
  static ApiEndpoint adminLogisticsGet(String id) => ApiEndpoint(HttpMethod.get, '/admin/warehouses/$id');
  /// PATCH /admin/warehouses/{id} — Editar depósito (ventana de rutas, capacidad, ubicación)
  static ApiEndpoint adminLogisticsUpdate(String id) => ApiEndpoint(HttpMethod.patch, '/admin/warehouses/$id');
  /// POST /admin/warehouses/{id}/staff — Agregar operador al depósito
  static ApiEndpoint adminLogisticsAddStaff(String id) => ApiEndpoint(HttpMethod.post, '/admin/warehouses/$id/staff');
  /// DELETE /admin/warehouses/{id}/staff/{staffId} — Quitar operador
  static ApiEndpoint adminLogisticsRemoveStaff(String id, String staffId) => ApiEndpoint(HttpMethod.delete, '/admin/warehouses/$id/staff/$staffId');
  /// GET /admin/delivery/runs — Rutas (filtros: depósito, estado, tipo, día)
  static const adminLogisticsRunsList = ApiEndpoint(HttpMethod.get, '/admin/delivery/runs');
  /// GET /admin/delivery/runs/{id} — Detalle de una ruta
  static ApiEndpoint adminLogisticsRunDetail(String id) => ApiEndpoint(HttpMethod.get, '/admin/delivery/runs/$id');
  /// PATCH /admin/delivery/runs/{id}/rider — Reasignar (o liberar) una ruta que no salió
  static ApiEndpoint adminLogisticsReassign(String id) => ApiEndpoint(HttpMethod.patch, '/admin/delivery/runs/$id/rider');
  /// POST /admin/delivery/runs/{id}/cancel — Cancelar una ruta que no salió
  static ApiEndpoint adminLogisticsCancel(String id) => ApiEndpoint(HttpMethod.post, '/admin/delivery/runs/$id/cancel');
  /// GET /admin/delivery/map — Mapa: repartidores conectados, rutas abiertas y depósitos
  static const adminLogisticsMap = ApiEndpoint(HttpMethod.get, '/admin/delivery/map');
  // ── DeliveryZones ─────────────────────────────────────────────────────
  /// GET /delivery-zones — Zonas de reparto para elegir
  static const deliveryZonesList = ApiEndpoint(HttpMethod.get, '/delivery-zones', requiresAuth: false);
  // ── AdminDeliveryZones ────────────────────────────────────────────────
  /// GET /admin/delivery-zones — Zonas de reparto (con cantidad de direcciones y tiendas)
  static const adminDeliveryZonesList = ApiEndpoint(HttpMethod.get, '/admin/delivery-zones');
  /// POST /admin/delivery-zones — Crear zona de reparto
  static const adminDeliveryZonesCreate = ApiEndpoint(HttpMethod.post, '/admin/delivery-zones');
  /// GET /admin/delivery-zones/{id} — Detalle de una zona
  static ApiEndpoint adminDeliveryZonesGet(String id) => ApiEndpoint(HttpMethod.get, '/admin/delivery-zones/$id');
  /// PATCH /admin/delivery-zones/{id} — Editar zona (nombre, código, color, orden, activa)
  static ApiEndpoint adminDeliveryZonesUpdate(String id) => ApiEndpoint(HttpMethod.patch, '/admin/delivery-zones/$id');
  /// DELETE /admin/delivery-zones/{id} — Desactivar zona
  static ApiEndpoint adminDeliveryZonesRemove(String id) => ApiEndpoint(HttpMethod.delete, '/admin/delivery-zones/$id');
  // ── Support ───────────────────────────────────────────────────────────
  /// POST /support — Crear ticket: disputar una orden, reportar una reseña o consulta general
  static const supportCreateTicket = ApiEndpoint(HttpMethod.post, '/support');
  /// GET /support/my-tickets — Mis tickets (disputas, reportes y consultas que abrí)
  static const supportGetMyTickets = ApiEndpoint(HttpMethod.get, '/support/my-tickets');
  /// GET /support/tickets — Listar tickets
  static const supportGetAllTickets = ApiEndpoint(HttpMethod.get, '/support/tickets');
  /// PATCH /support/ticket/{id}/resolve — Resolver ticket (y ejecutar la acción sobre la orden/reseña)
  static ApiEndpoint supportResolveTicket(String id) => ApiEndpoint(HttpMethod.patch, '/support/ticket/$id/resolve');
  /// GET /support/stats — Estadísticas del dashboard
  static const supportGetAdminStats = ApiEndpoint(HttpMethod.get, '/support/stats');
  // ── Reviews ───────────────────────────────────────────────────────────
  /// POST /reviews/order/{orderId} — Reseñar una compra
  static ApiEndpoint reviewsCreateReview(String orderId) => ApiEndpoint(HttpMethod.post, '/reviews/order/$orderId');
  static ApiEndpoint reviewsCreateChatReview(String sessionId) =>
      ApiEndpoint(HttpMethod.post, '/reviews/chat/$sessionId');
  /// GET /reviews/product/{productId} — Reseñas de un producto + promedio
  static ApiEndpoint reviewsGetProductReviews(String productId) => ApiEndpoint(HttpMethod.get, '/reviews/product/$productId', requiresAuth: false);
  /// GET /reviews/seller/{sellerId} — Reseñas de una tienda (vendedor) + promedio
  static ApiEndpoint reviewsGetSellerReviews(String sellerId) => ApiEndpoint(HttpMethod.get, '/reviews/seller/$sellerId', requiresAuth: false);
  /// GET /reviews/mine — Mis reseñas
  static const reviewsGetMyReviews = ApiEndpoint(HttpMethod.get, '/reviews/mine');
  /// PATCH /reviews/{id} — Editar mi reseña
  static ApiEndpoint reviewsUpdateReview(String id) => ApiEndpoint(HttpMethod.patch, '/reviews/$id');
  /// DELETE /reviews/{id} — Ocultar una reseña (moderación)
  static ApiEndpoint reviewsHideReview(String id) => ApiEndpoint(HttpMethod.delete, '/reviews/$id');
  /// POST /reviews/{id}/reply — Responder una reseña recibida (vendedor)
  static ApiEndpoint reviewsReplyToReview(String id) => ApiEndpoint(HttpMethod.post, '/reviews/$id/reply');
  /// DELETE /reviews/mine/{id} — Eliminar mi reseña (soft delete)
  static ApiEndpoint reviewsRemoveMyReview(String id) => ApiEndpoint(HttpMethod.delete, '/reviews/mine/$id');
  // ── Featured ──────────────────────────────────────────────────────────
  /// GET /featured/credits — Mis premios de destacado (beneficio del plan) y avance
  static const featuredMyCredits = ApiEndpoint(HttpMethod.get, '/featured/credits');
  /// POST /featured/credits/{id}/redeem — Canjear un premio por días de destacado de un producto
  static ApiEndpoint featuredRedeem(String id) => ApiEndpoint(HttpMethod.post, '/featured/credits/$id/redeem');
  /// GET /featured/rates — Tarifas diarias de destacado vigentes
  static const featuredRates = ApiEndpoint(HttpMethod.get, '/featured/rates', requiresAuth: false);
  /// GET /featured/availability — Precio y cupos disponibles para un rango
  static const featuredAvailability = ApiEndpoint(HttpMethod.get, '/featured/availability', requiresAuth: false);
  /// POST /featured/placements — Comprar días de destacado (genera QR)
  static const featuredCreate = ApiEndpoint(HttpMethod.post, '/featured/placements');
  /// GET /featured/placements/mine — Mis destacados
  static const featuredMine = ApiEndpoint(HttpMethod.get, '/featured/placements/mine');
  // ── FeaturedAdmin ─────────────────────────────────────────────────────
  /// GET /admin/featured/credits — Premios de destacado de las tiendas (beneficio "cada N ventas")
  static const featuredAdminCreditsList = ApiEndpoint(HttpMethod.get, '/admin/featured/credits');
  /// GET /admin/featured/rates — Todas las tarifas de destacado
  static const featuredAdminRates = ApiEndpoint(HttpMethod.get, '/admin/featured/rates');
  /// POST /admin/featured/rates — Crear o actualizar tarifa diaria de destacado
  static const featuredAdminUpsertRate = ApiEndpoint(HttpMethod.post, '/admin/featured/rates');
  /// DELETE /admin/featured/rates/{id} — Eliminar (o desactivar si tiene compras) una tarifa
  static ApiEndpoint featuredAdminDeleteRate(String id) => ApiEndpoint(HttpMethod.delete, '/admin/featured/rates/$id');
  /// GET /admin/featured/placements — Listar destacados comprados
  static const featuredAdminPlacements = ApiEndpoint(HttpMethod.get, '/admin/featured/placements');
  /// PATCH /admin/featured/placements/{id}/cancel — Cancelar destacado (reembolso prorrateado opcional)
  static ApiEndpoint featuredAdminCancel(String id) => ApiEndpoint(HttpMethod.patch, '/admin/featured/placements/$id/cancel');
  /// GET /admin/featured/revenue — Ingresos por destacados por día
  static const featuredAdminRevenue = ApiEndpoint(HttpMethod.get, '/admin/featured/revenue');
  // ── PlansPublic ───────────────────────────────────────────────────────
  /// GET /plans — Planes disponibles para las tiendas
  static const plansPublicList = ApiEndpoint(HttpMethod.get, '/plans', requiresAuth: false);
  // ── MySubscription ────────────────────────────────────────────────────
  /// GET /stores/me/subscription — Mi plan
  static const mySubscriptionMine = ApiEndpoint(HttpMethod.get, '/stores/me/subscription');
  /// POST /stores/me/subscription — Elegir un plan
  static const mySubscriptionSubscribe = ApiEndpoint(HttpMethod.post, '/stores/me/subscription');
  /// PATCH /stores/me/subscription — Renovación automática / cancelar al fin del período
  static const mySubscriptionUpdate = ApiEndpoint(HttpMethod.patch, '/stores/me/subscription');
  /// POST /stores/me/subscription/renew — Renovar mi plan
  static const mySubscriptionRenew = ApiEndpoint(HttpMethod.post, '/stores/me/subscription/renew');
  /// DELETE /stores/me/subscription/pending — Cancelar el pago de plan pendiente
  static const mySubscriptionCancelPending = ApiEndpoint(HttpMethod.delete, '/stores/me/subscription/pending');
  // ── AdminPlans ────────────────────────────────────────────────────────
  /// GET /admin/plans — Todos los planes (incluye opciones inactivas)
  static const adminPlansList = ApiEndpoint(HttpMethod.get, '/admin/plans');
  /// POST /admin/plans — Crear plan
  static const adminPlansCreate = ApiEndpoint(HttpMethod.post, '/admin/plans');
  /// GET /admin/plans/subscriptions — Suscripciones de las tiendas (filtros: estado, vencen antes de, tienda)
  static const adminPlansSubscriptions = ApiEndpoint(HttpMethod.get, '/admin/plans/subscriptions');
  /// GET /admin/plans/revenue — Ingresos por suscripciones por plan
  static const adminPlansRevenue = ApiEndpoint(HttpMethod.get, '/admin/plans/revenue');
  /// POST /admin/plans/sellers/{sellerId}/assign — Asignar un plan a una tienda
  static ApiEndpoint adminPlansAssign(String sellerId) => ApiEndpoint(HttpMethod.post, '/admin/plans/sellers/$sellerId/assign');
  /// GET /admin/plans/{id} — Detalle de un plan
  static ApiEndpoint adminPlansGet(String id) => ApiEndpoint(HttpMethod.get, '/admin/plans/$id');
  /// PATCH /admin/plans/{id} — Editar plan (límites, visibilidad, respaldo, por defecto)
  static ApiEndpoint adminPlansUpdate(String id) => ApiEndpoint(HttpMethod.patch, '/admin/plans/$id');
  /// DELETE /admin/plans/{id} — Eliminar plan (baja lógica)
  static ApiEndpoint adminPlansRemove(String id) => ApiEndpoint(HttpMethod.delete, '/admin/plans/$id');
  /// POST /admin/plans/{id}/options — Agregar o cambiar la opción de un período
  static ApiEndpoint adminPlansUpsertOption(String id) => ApiEndpoint(HttpMethod.post, '/admin/plans/$id/options');
  /// DELETE /admin/plans/{id}/options/{optionId} — Desactivar una opción
  static ApiEndpoint adminPlansDeactivateOption(String id, String optionId) => ApiEndpoint(HttpMethod.delete, '/admin/plans/$id/options/$optionId');
  static ApiEndpoint chatOffers(String sessionId, {required HttpMethod method}) =>
      ApiEndpoint(method, '/chat/sessions/$sessionId/offers');
  static ApiEndpoint chatCancelOffer(String offerId) =>
      ApiEndpoint(HttpMethod.post, '/chat/offers/$offerId/cancel');
  static ApiEndpoint chatPayOffer(String offerId) =>
      ApiEndpoint(HttpMethod.post, '/chat/offers/$offerId/pay');

  // ── Admin ─────────────────────────────────────────────────────────────
  /// GET /admin/users — Listar usuarios
  static const adminGetUsers = ApiEndpoint(HttpMethod.get, '/admin/users');
  /// GET /admin/kyc-pending — Vendedores con KYC por revisar (PENDING y MANUAL_REVIEW)
  static const adminGetPendingKyc = ApiEndpoint(HttpMethod.get, '/admin/kyc-pending');
  /// PATCH /admin/kyc/{sellerId} — Cambiar el estado KYC de un vendedor (aprobar / rechazar)
  static ApiEndpoint adminUpdateKycStatus(String sellerId) => ApiEndpoint(HttpMethod.patch, '/admin/kyc/$sellerId');
  /// PATCH /admin/users/{userId}/status — Cambiar el estado de cuenta de un usuario (banear / reactivar)
  static ApiEndpoint adminUpdateUserStatus(String userId) => ApiEndpoint(HttpMethod.patch, '/admin/users/$userId/status');
  /// PATCH /admin/users/{userId}/strikes/reset — Resetear strikes del chat a 0
  static ApiEndpoint adminResetUserStrikes(String userId) => ApiEndpoint(HttpMethod.patch, '/admin/users/$userId/strikes/reset');
  /// GET /admin/audit-logs — Registros de auditoría
  static const adminGetAuditLogs = ApiEndpoint(HttpMethod.get, '/admin/audit-logs');
  /// PATCH /admin/orders/{orderId}/resolve-dispute — Resolver la disputa de una orden
  static ApiEndpoint adminResolveDispute(String orderId) => ApiEndpoint(HttpMethod.patch, '/admin/orders/$orderId/resolve-dispute');
  // ── AdminOrders ───────────────────────────────────────────────────────
  /// GET /admin/orders — Buscar órdenes (soporte)
  static const adminOrdersSearch = ApiEndpoint(HttpMethod.get, '/admin/orders');
  /// GET /admin/orders/{id} — Detalle de una orden (soporte)
  static ApiEndpoint adminOrdersDetail(String id) => ApiEndpoint(HttpMethod.get, '/admin/orders/$id');
  /// POST /admin/orders/{id}/payout/retry — Reintentar el pago a la tienda de una orden con el pago fallido
  static ApiEndpoint adminOrdersRetryPayout(String id) => ApiEndpoint(HttpMethod.post, '/admin/orders/$id/payout/retry');
  /// PATCH /admin/products/{id}/status — Moderar una publicación: bajarla (BANNED) o restituirla (ACTIVE)
  static ApiEndpoint adminOrdersModerateProduct(String id) => ApiEndpoint(HttpMethod.patch, '/admin/products/$id/status');
  // ── Health ────────────────────────────────────────────────────────────
  /// GET /health — Health check (base de datos y Redis)
  static const healthCheck = ApiEndpoint(HttpMethod.get, '/health', requiresAuth: false);
  // ── Identity ──────────────────────────────────────────────────────────
  /// GET /identity/verifications/me — Mis verificaciones de identidad (la última por propósito)
  static const identityMine = ApiEndpoint(HttpMethod.get, '/identity/verifications/me');
  /// POST /identity/verifications — Iniciar verificación (vendedor o repartidor)
  static const identityStart = ApiEndpoint(HttpMethod.post, '/identity/verifications');
  /// PUT /identity/verifications/{id}/documents/{kind} — Subir foto: CI_FRONT, CI_BACK o SELFIE
  static ApiEndpoint identityUpload(String id, String kind) => ApiEndpoint(HttpMethod.put, '/identity/verifications/$id/documents/$kind', multipart: true);
  /// POST /identity/verifications/{id}/submit — Enviar a verificar
  static ApiEndpoint identitySubmit(String id) => ApiEndpoint(HttpMethod.post, '/identity/verifications/$id/submit');
  // Endpoints de Didit añadidos a mano hasta volver a ejecutar el generador.
  /// POST /identity/verifications/didit-session — Iniciar o continuar sesión en Didit
  static const identityDiditSession = ApiEndpoint(HttpMethod.post, '/identity/verifications/didit-session');
  /// POST /identity/verifications/{id}/didit-sync — Actualizar el estado desde Didit
  static ApiEndpoint identityDiditSync(String id) => ApiEndpoint(HttpMethod.post, '/identity/verifications/$id/didit-sync');
  // ── AdminIdentity ─────────────────────────────────────────────────────
  /// GET /admin/identity/verifications — Verificaciones para revisar (por defecto MANUAL_REVIEW)
  static const adminIdentityList = ApiEndpoint(HttpMethod.get, '/admin/identity/verifications');
  /// GET /admin/identity/verifications/{id} — Detalle para revisar: fotos, CI declarado, OCR, puntajes y el mismo CI en otras cuentas
  static ApiEndpoint adminIdentityGet(String id) => ApiEndpoint(HttpMethod.get, '/admin/identity/verifications/$id');
  /// POST /admin/identity/verifications/{id}/decision — Aprobar o rechazar una verificación
  static ApiEndpoint adminIdentityDecide(String id) => ApiEndpoint(HttpMethod.post, '/admin/identity/verifications/$id/decision');
  // ── Analytics ─────────────────────────────────────────────────────────
  /// POST /analytics/views — Registrar una vista (clic) de producto o tienda
  static const analyticsRecord = ApiEndpoint(HttpMethod.post, '/analytics/views', requiresAuth: false);
  // ── Home ──────────────────────────────────────────────────────────────
  /// GET /home/featured — Destacados de la portada (productos o tiendas)
  static const homeFeatured = ApiEndpoint(HttpMethod.get, '/home/featured', requiresAuth: false);

  /// GET /home/offers: productos con oferta vigente en la portada.
  static const homeOffers = ApiEndpoint(HttpMethod.get, '/home/offers', requiresAuth: false);
  // ── Share ─────────────────────────────────────────────────────────────
  /// GET /config/share — Configuración de los enlaces para compartir
  static const shareConfig = ApiEndpoint(HttpMethod.get, '/config/share', requiresAuth: false);

  // Rutas manuales. Lives no está en el OpenAPI.
  static const livesList = ApiEndpoint(HttpMethod.get, '/lives', requiresAuth: false);
  static const livesRecommended = ApiEndpoint(HttpMethod.get, '/lives/recommended', requiresAuth: false);
  static const livesGiftTypes = ApiEndpoint(HttpMethod.get, '/lives/gifts', requiresAuth: false);
  static const livesMine = ApiEndpoint(HttpMethod.get, '/lives/me');
  static const livesEligibility = ApiEndpoint(HttpMethod.get, '/lives/me/eligibility');
  static const livesEarnings = ApiEndpoint(HttpMethod.get, '/lives/me/earnings');
  static const livesWithdrawEarnings = ApiEndpoint(HttpMethod.post, '/lives/me/earnings/withdraw');
  static const livesCreate = ApiEndpoint(HttpMethod.post, '/lives');
  static ApiEndpoint livesDetail(String id) => ApiEndpoint(HttpMethod.get, '/lives/$id', requiresAuth: false);
  static ApiEndpoint livesUpdate(String id) => ApiEndpoint(HttpMethod.patch, '/lives/$id');
  static ApiEndpoint livesSetCatalog(String id) => ApiEndpoint(HttpMethod.put, '/lives/$id/products');
  static ApiEndpoint livesPin(String id) => ApiEndpoint(HttpMethod.post, '/lives/$id/pin');
  static ApiEndpoint livesStart(String id) => ApiEndpoint(HttpMethod.post, '/lives/$id/start');
  static ApiEndpoint livesEnd(String id) => ApiEndpoint(HttpMethod.post, '/lives/$id/end');
  static ApiEndpoint livesModerate(String id) => ApiEndpoint(HttpMethod.post, '/lives/$id/moderation');
  static ApiEndpoint livesGiftSummary(String id) => ApiEndpoint(HttpMethod.get, '/lives/$id/gifts/summary');
  static ApiEndpoint livesJoin(String id) => ApiEndpoint(HttpMethod.post, '/lives/$id/join', requiresAuth: false);
  static ApiEndpoint livesSendGift(String id) => ApiEndpoint(HttpMethod.post, '/lives/$id/gifts');
  static const coinsPackages = ApiEndpoint(HttpMethod.get, '/coins/packages', requiresAuth: false);
  static const coinsWallet = ApiEndpoint(HttpMethod.get, '/coins/wallet');
  static const coinsHistory = ApiEndpoint(HttpMethod.get, '/coins/history');
  static const coinsPurchase = ApiEndpoint(HttpMethod.post, '/coins/purchase');
  static const adminLivesList = ApiEndpoint(HttpMethod.get, '/admin/lives');
  static ApiEndpoint adminLivesEnd(String id) => ApiEndpoint(HttpMethod.post, '/admin/lives/$id/end');
  static const adminLivesGiftTypes = ApiEndpoint(HttpMethod.get, '/admin/lives/gifts');
  static const adminLivesCreateGift = ApiEndpoint(HttpMethod.post, '/admin/lives/gifts');
  static ApiEndpoint adminLivesUpdateGift(String id) => ApiEndpoint(HttpMethod.patch, '/admin/lives/gifts/$id');
  static ApiEndpoint adminLivesDeleteGift(String id) => ApiEndpoint(HttpMethod.delete, '/admin/lives/gifts/$id');
  static const adminLivesCoinValue = ApiEndpoint(HttpMethod.put, '/admin/lives/coin-value');
  static const adminLivesPackages = ApiEndpoint(HttpMethod.get, '/admin/lives/coin-packages');
  static const adminLivesCreatePackage = ApiEndpoint(HttpMethod.post, '/admin/lives/coin-packages');
  static ApiEndpoint adminLivesUpdatePackage(String id) => ApiEndpoint(HttpMethod.patch, '/admin/lives/coin-packages/$id');
  static ApiEndpoint adminLivesDeletePackage(String id) => ApiEndpoint(HttpMethod.delete, '/admin/lives/coin-packages/$id');
  static const adminLivesAdjust = ApiEndpoint(HttpMethod.post, '/admin/lives/coins/adjust');
  static const adminLivesGiftPayouts = ApiEndpoint(HttpMethod.get, '/admin/lives/gift-payouts');
  static ApiEndpoint adminLivesRetryPayout(String id) => ApiEndpoint(HttpMethod.post, '/admin/lives/gift-payouts/$id/retry');
}

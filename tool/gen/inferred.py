# Esquemas que el Swagger NO documenta (respuesta sin schema) y cambios del
# backend que todavía no llegaron en un openapi.json.
#
# v3 (2026-10-05) declara las 158 respuestas, así que SCHEMAS/RESPONSES están
# vacíos. Si en una versión futura un endpoint vuelve a salir sin esquema, se
# agrega aquí: SCHEMAS[nombre] = {...} y RESPONSES[operationId] = 'Nombre' o '[Nombre]'.
#
# patch(spec): delivery prioritario y ganancias (2026-10-06), tomado del
# documento «Integración front: delivery prioritario y ganancias». Cuando
# llegue el openapi.json que ya los trae, vaciar patch() (dejar `return`) y
# regenerar: comparar los nombres de esquema con los que se usan aquí.

import json

SCHEMAS = {}

RESPONSES = {}

_DT = {'type': 'string', 'enum': ['STANDARD', 'PRIORITY']}


def _s(desc, ex=None, nullable=False):
    p = {'type': 'string', 'description': desc}
    if ex is not None:
        p['example'] = ex
    if nullable:
        p['nullable'] = True
    return p


def _ref(n):
    return {'$ref': '#/components/schemas/' + n}


def _add(SC, name, props, required=()):
    sch = SC[name]
    sch.setdefault('properties', {}).update(props)
    if required:
        sch.setdefault('required', [])
        sch['required'] += [r for r in required if r not in sch['required']]


def _param(name, schema, required=False):
    return {'name': name, 'required': required, 'in': 'query', 'schema': schema}


def _totals_props():
    return {
        'orders': {'type': 'integer', 'example': 42},
        'units': {'type': 'integer', 'example': 57},
        'grossSales': _s('Ventas brutas (productos con oferta aplicada)', '8400'),
        'commission': _s('Comisión de la plataforma', '420'),
        'netAmount': _s('Ingreso neto de la tienda', '7980'),
        'costAmount': _s('Inversión: valor de compra de lo vendido', '5100'),
        'profit': _s('Ganancia real = neto − inversión, solo de ventas con costo (null si ninguna lo tiene)', '2690', True),
        'marginPercent': _s('profit / neto de esas ventas × 100', '34.53', True),
        'ordersWithoutCost': {'type': 'integer', 'example': 3, 'description': 'Ventas sin costo cargado (no entran en profit)'},
        'netWithoutCost': _s('Ingreso neto de las ventas sin costo', '190'),
    }


_TOTALS_REQ = ['orders', 'units', 'grossSales', 'commission', 'netAmount', 'costAmount', 'profit',
               'marginPercent', 'ordersWithoutCost', 'netWithoutCost']


def _patch_priority(spec, SC):
    dt_body = dict(_DT, default='STANDARD',
                   description='Tipo de delivery para todo el checkout. PRIORITY solo dentro de la misma ciudad.')
    for n in ('CheckoutCartDto', 'QuoteOrderDto', 'CreateOrderDto'):
        _add(SC, n, {'deliveryType': dt_body})

    SC['DeliveryOptionDto'] = {
        'type': 'object',
        'description': 'Opción del selector de delivery de la cotización.',
        'required': ['type', 'available', 'reason', 'deliveryAmount', 'totalAmount'],
        'properties': {
            'type': _DT,
            'available': {'type': 'boolean'},
            'reason': _s('Por qué no está disponible', None, True),
            'deliveryAmount': _s('Envío con esta opción (null si no está disponible)', '25', True),
            'totalAmount': _s('Total con esta opción (null si no está disponible)', '225', True),
        },
    }
    _add(SC, 'CheckoutQuoteResponseDto', {
        'deliveryType': dict(_DT, description='Tipo con el que salen los montos. Si se pidió PRIORITY y no aplica, vuelve STANDARD'),
        'deliveryError': _s('Motivo cuando se pidió PRIORITY y no aplica (canCheckout = false)', None, True),
        'deliveryOptions': {'type': 'array', 'description': 'Siempre [STANDARD, PRIORITY]', 'items': _ref('DeliveryOptionDto')},
    }, ['deliveryType', 'deliveryError', 'deliveryOptions'])

    for n in ('QuoteShipmentDto', 'ShipmentEntity', 'RiderShipmentDto', 'RiderShipmentActionDto',
              'AdminShipmentActionDto', 'SaleShipmentDto'):
        _add(SC, n, {'deliveryType': dict(_DT, example='STANDARD',
                                          description='STANDARD | PRIORITY. deliveryFee ya trae la tarifa de ese tipo')},
             ['deliveryType'])

    _add(SC, 'DeliveryRateEntity', {
        'priorityFee': _s('Tarifa del delivery prioritario (Bs). null = sin prioritario en esta zona', '25', True)},
        ['priorityFee'])
    _add(SC, 'UpsertDeliveryRateDto', {
        'priorityFee': {'type': 'number', 'nullable': True, 'example': 25,
                        'description': 'null quita el prioritario; omitirlo al actualizar conserva el valor. No puede ser menor que fee'}})

    SC['DeliveryTypeTotalsDto'] = {
        'type': 'object', 'required': ['shipments', 'fees'],
        'properties': {'shipments': {'type': 'integer', 'example': 30}, 'fees': _s('Tarifas cobradas', '450')},
    }
    SC['DeliveryReportByTypeDto'] = {
        'type': 'object', 'required': ['STANDARD', 'PRIORITY'],
        'properties': {'STANDARD': _ref('DeliveryTypeTotalsDto'), 'PRIORITY': _ref('DeliveryTypeTotalsDto')},
    }
    _add(SC, 'DeliveryReportDto', {'byDeliveryType': _ref('DeliveryReportByTypeDto')}, ['byDeliveryType'])
    _add(SC, 'DeliveryReportItemDto', {
        'priorityDeliveries': {'type': 'integer', 'example': 3},
        'priorityFees': _s('Tarifas de sus envíos prioritarios', '75'),
    }, ['priorityDeliveries', 'priorityFees'])

    for path in ('/orders/my-sales', '/admin/delivery/shipments'):
        op = spec['paths'][path]['get']
        if not any(p['name'] == 'deliveryType' for p in op.get('parameters', [])):
            op.setdefault('parameters', []).append(_param('deliveryType', _DT))


def _patch_profit(spec, SC):
    _add(SC, 'CreateProductDto', {'costPrice': {'type': 'number', 'example': 120,
                                                'description': 'Valor de compra por unidad (privado del dueño), ≥ 0'}})
    _add(SC, 'UpdateProductDto', {'costPrice': {'type': 'number', 'nullable': True, 'example': 120,
                                                'description': 'null lo borra. No altera las ventas ya hechas'}})
    own = {
        'costPrice': _s('Valor de compra por unidad (solo el dueño)', '120', True),
        'commissionPercentage': _s('Comisión del plan actual (%)', '5', True),
        'unitNet': _s('price − comisión del plan actual', '190', True),
        'unitProfit': _s('unitNet − costPrice; null sin costo; negativo = vende a pérdida', '70', True),
        'marginPercent': _s('unitProfit / price × 100', '35', True),
    }
    for n in ('ProductWithSubcategoryDto', 'OwnProductDto'):
        _add(SC, n, own)
    _add(SC, 'SaleListItemDto', {
        'unitCost': _s('Valor de compra por unidad copiado al vender. Solo para el dueño', '60', True),
        'costAmount': _s('unitCost × quantity. Solo para el dueño', '120', True),
        'profit': _s('netAmount − costAmount (null sin costo). Solo para el dueño', '70', True),
    })

    SC['EarningsTotalsDto'] = {'type': 'object', 'required': _TOTALS_REQ, 'properties': _totals_props()}
    SC['EarningsByStatusDto'] = {
        'type': 'object', 'required': ['released', 'held', 'disputed'],
        'properties': {'released': _ref('EarningsTotalsDto'), 'held': _ref('EarningsTotalsDto'),
                       'disputed': _ref('EarningsTotalsDto')},
    }
    SC['EarningsSeriesItemDto'] = {
        'type': 'object', 'required': ['period'] + _TOTALS_REQ,
        'properties': dict({'period': _s('YYYY-MM-DD o YYYY-MM', '2026-10-05')}, **_totals_props()),
    }
    SC['EarningsTopProductDto'] = {
        'type': 'object', 'required': ['id', 'title', 'imageUrl'] + _TOTALS_REQ,
        'properties': dict({'id': {'type': 'string'}, 'title': {'type': 'string', 'example': 'Jean'},
                            'imageUrl': _s('Primera imagen', None, True)}, **_totals_props()),
    }
    SC['StoreEarningsDto'] = {
        'type': 'object',
        'required': ['from', 'to', 'groupBy', 'timezone', 'currency', 'totals', 'byStatus', 'series', 'topProducts'],
        'properties': {
            'from': {'type': 'string', 'format': 'date-time'},
            'to': {'type': 'string', 'format': 'date-time'},
            'groupBy': {'type': 'string', 'enum': ['day', 'month']},
            'timezone': {'type': 'string', 'example': 'America/La_Paz'},
            'currency': {'type': 'string', 'example': 'BOB'},
            'totals': _ref('EarningsTotalsDto'),
            'byStatus': _ref('EarningsByStatusDto'),
            'series': {'type': 'array', 'description': 'Solo períodos con ventas', 'items': _ref('EarningsSeriesItemDto')},
            'topProducts': {'type': 'array', 'description': 'Top 10 por ganancia; sin costo al final',
                            'items': _ref('EarningsTopProductDto')},
        },
    }
    spec['paths']['/stores/me/earnings'] = {'get': {
        'operationId': 'Stores_getMyEarnings',
        'summary': 'Ingresos y ganancia de la tienda',
        'description': ('Totales, liberado/retenido/disputa, serie para el gráfico y top de productos. Cuenta las ventas '
                        'pagadas por fecha de pago (hora de Bolivia); las reembolsadas no cuentan. Rango máximo 366 días.'
                        '\n\n**Acceso:** requiere `Authorization: Bearer <accessToken>` y rol `SELLER` (el encargado recibe 403).'),
        'tags': ['Stores'],
        'security': [{'bearer': []}],
        'parameters': [
            _param('from', {'type': 'string', 'example': '2026-10-01'}),
            _param('to', {'type': 'string', 'example': '2026-10-31'}),
            _param('groupBy', {'type': 'string', 'enum': ['day', 'month'], 'default': 'day'}),
        ],
        'responses': {'200': {'description': '', 'content': {'application/json': {'schema': _ref('StoreEarningsDto')}}}},
    }}


def _op(op_id, summary, tag, access, params=None, body=None, resp=None, desc=''):
    o = {
        'operationId': op_id,
        'summary': summary,
        'description': (desc + '\n\n' if desc else '') + '**Acceso:** ' + access,
        'tags': [tag],
        'security': [{'bearer': []}] if 'Bearer' in access else [],
        'parameters': params or [],
        'responses': {'200': {'description': ''}},
    }
    if body:
        o['requestBody'] = {'required': True, 'content': {'application/json': {'schema': _ref(body)}}}
    if resp:
        o['responses'] = {'200': {'description': '', 'content': {'application/json': {'schema': _ref(resp)}}}}
    return o


def _path_param(name):
    return {'name': name, 'required': True, 'in': 'path', 'schema': {'type': 'string'}}


_BEARER = 'requiere `Authorization: Bearer <accessToken>`'


def _patch_2026_10_15(spec, SC):
    """Guía «lo nuevo del back (pedidos del 15-10-2026)». Cuando llegue el
    openapi.json con 233 operaciones, borrar esta función y regenerar."""
    P = spec['paths']

    # §2 Cambiar correo o celular.
    SC['RequestContactChangeDto'] = {
        'type': 'object', 'required': ['currentPassword'],
        'properties': {
            'email': _s('Correo nuevo (mandar solo uno: email o phone)', 'nuevo@correo.com'),
            'phone': _s('Celular nuevo, +591 y 8 dígitos', '+59171234567'),
            'currentPassword': _s('Contraseña actual', 'Password123!'),
        },
    }
    SC['ContactChangeRequestedDto'] = {
        'type': 'object', 'required': ['changeId', 'channel', 'sentTo', 'expiresAt'],
        'properties': {
            'changeId': {'type': 'string', 'example': '3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70'},
            'channel': {'type': 'string', 'enum': ['EMAIL', 'SMS'], 'example': 'EMAIL'},
            'sentTo': _s('Destino enmascarado', 'nu***@correo.com'),
            'expiresAt': {'type': 'string', 'format': 'date-time', 'description': 'Vence en 10 min'},
        },
    }
    SC['ConfirmContactChangeDto'] = {
        'type': 'object', 'required': ['code'],
        'properties': {'code': _s('Código de 6 dígitos', '123456')},
    }
    P['/users/me/contact-change'] = {'post': _op(
        'Users_requestContactChange', 'Pedir el código para cambiar correo o celular', 'Users',
        _BEARER + ' (cualquier rol). 401 «La contraseña actual no es correcta» no cierra la sesión.',
        body='RequestContactChangeDto', resp='ContactChangeRequestedDto')}
    P['/users/me/contact-change/{changeId}/confirm'] = {'post': _op(
        'Users_confirmContactChange', 'Confirmar el cambio con el código', 'Users',
        _BEARER + ' (cualquier rol).', params=[_path_param('changeId')], body='ConfirmContactChangeDto',
        desc='Respuesta: el perfil (igual que GET /users/me) + `accessToken`. Cierra todas las sesiones, incluida la actual: guardar el token nuevo.')}

    # §3 Recuperar la contraseña con código.
    rp = SC['ResetPasswordDto']
    rp['properties']['email'] = _s('Correo de la cuenta (con `code`)', 'user@market.com')
    rp['properties']['code'] = _s('Código de 6 dígitos del correo (con `email`)', '123456')
    rp['properties']['token']['description'] = 'Token del enlace del correo. Alternativa a { email, code }'
    rp['required'] = ['password']

    # §4 «Otro problema» (GENERAL).
    topic = {'type': 'string', 'enum': ['ACCOUNT', 'PAYOUT', 'RIDER', 'OTHER'], 'example': 'ACCOUNT',
             'description': 'Solo GENERAL'}
    ct = SC['CreateTicketDto']
    ct['properties']['entityType']['enum'] = ['ORDER', 'REVIEW', 'GENERAL']
    ct['properties']['entityType']['description'] = 'ORDER (disputa), REVIEW (reportar reseña) o GENERAL (otro problema, con topic)'
    ct['properties']['topic'] = topic
    ct['properties']['relatedEntityId']['description'] = 'Id de la orden o de la reseña. No se manda en GENERAL'
    ct['required'] = ['entityType', 'reason']
    for n in ('SupportTicketEntity', 'AdminSupportTicketDto'):
        props = SC[n]['properties']
        props['topic'] = dict(topic, nullable=True, description='null salvo en GENERAL')
        if 'enum' in props.get('entityType', {}) and 'GENERAL' not in props['entityType']['enum']:
            props['entityType']['enum'].append('GENERAL')
    _add(SC, 'TicketRelatedDto', {
        'userName': _s('GENERAL: quién escribió', 'Daniela Rojas', True),
        'phone': _s('GENERAL: celular de quien escribió', '+59170000001', True),
    })
    for path in ('/support/tickets', '/support/my-tickets'):
        for prm in P[path]['get']['parameters']:
            if prm['name'] == 'entityType':
                prm['schema']['enum'] = ['ORDER', 'REVIEW', 'PAYMENT', 'GENERAL']

    # §5 Chat de la tienda desde una venta.
    cs = SC['CreateChatSessionDto']
    cs['properties']['orderId'] = _s('Tienda (dueño o encargado): orden pagada. Alternativa a productId', '3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70')
    cs['properties']['productId']['description'] = 'Comprador: producto sobre el que se consulta'
    cs['required'] = []

    # §6 Ganancias del repartidor.
    counts = {
        'deliveries': {'type': 'integer', 'example': 12, 'description': 'Envíos entregados'},
        'pickups': {'type': 'integer', 'example': 3, 'description': 'Recojos (prioritarios / directos)'},
        'dropoffs': {'type': 'integer', 'example': 12, 'description': 'Entregas al comprador'},
        'pickupStops': {'type': 'integer', 'example': 20, 'description': 'Recojos en tiendas de sus rutas'},
        'priorityDeliveries': {'type': 'integer', 'example': 2},
        'fees': _s('Delivery cobrado al comprador en sus envíos (no es un saldo)', '180'),
        'priorityFees': _s('De eso, prioritario', '50'),
        'failed': {'type': 'integer', 'example': 1},
    }
    SC['RiderEarningsItemDto'] = {
        'type': 'object', 'required': ['period'] + list(counts),
        'properties': dict({'period': _s('YYYY-MM-DD (día o lunes de la semana)', '2026-10-13')}, **counts),
    }
    SC['RiderEarningsDto'] = {
        'type': 'object',
        'required': ['from', 'to', 'groupBy', 'timezone', 'currency', 'riderType', 'paidOutsideApp', 'items'] + list(counts),
        'properties': dict({
            'from': {'type': 'string', 'format': 'date-time'},
            'to': {'type': 'string', 'format': 'date-time'},
            'groupBy': {'type': 'string', 'enum': ['day', 'week']},
            'timezone': {'type': 'string', 'example': 'America/La_Paz'},
            'currency': {'type': 'string', 'example': 'BOB'},
            'riderType': {'type': 'string', 'enum': ['PRIORITY', 'STANDARD'], 'example': 'STANDARD'},
            'paidOutsideApp': {'type': 'boolean', 'description': 'Al repartidor se le paga fuera de la app'},
            'items': {'type': 'array', 'description': 'Solo períodos con actividad', 'items': _ref('RiderEarningsItemDto')},
        }, **counts),
    }
    P['/delivery/me/earnings'] = {'get': _op(
        'Delivery_getMyEarnings', 'Ganancias del repartidor', 'Delivery', _BEARER + ' y rol `DELIVERY`.',
        params=[_param('from', {'type': 'string', 'example': '2026-10-01'}),
                _param('to', {'type': 'string', 'example': '2026-10-31'}),
                _param('groupBy', {'type': 'string', 'enum': ['day', 'week'], 'default': 'day'})],
        resp='RiderEarningsDto',
        desc='Sin from/to: últimos 30 días. Máximo 366 días.')}

    # §7 Admin: buscar órdenes.
    SC['AdminOrderProductDto'] = {'type': 'object', 'required': ['id', 'title', 'status'], 'properties': {
        'id': {'type': 'string'}, 'title': {'type': 'string', 'example': 'Polera oversize'},
        'imageUrl': _s('Primera imagen', None, True),
        'status': {'type': 'string', 'enum': ['ACTIVE', 'PAUSED', 'BANNED'], 'example': 'ACTIVE'}}}
    SC['AdminOrderSellerDto'] = {'type': 'object', 'required': ['id', 'storeName'], 'properties': {
        'id': {'type': 'string'}, 'storeName': {'type': 'string', 'example': 'Tienda Don Pepe'},
        'logoUrl': _s('', None, True), 'email': _s('', None, True), 'phone': _s('', None, True)}}
    SC['AdminOrderBuyerDto'] = {'type': 'object', 'required': ['id'], 'properties': {
        'id': {'type': 'string'}, 'userId': _s('', None, True), 'displayName': _s('', 'Daniela Rojas', True),
        'email': _s('', None, True), 'phone': _s('', None, True)}}
    SC['AdminOrderShipmentDto'] = {'type': 'object', 'required': ['id', 'status'], 'properties': {
        'id': {'type': 'string'},
        'status': {'type': 'string', 'enum': ['AWAITING_STORE', 'READY_FOR_PICKUP', 'ASSIGNED', 'PICKED_UP', 'AT_WAREHOUSE', 'WITH_CARRIER', 'AT_DEST_CITY', 'IN_TRANSIT', 'DELIVERED', 'FAILED_DELIVERY', 'RETURNED_TO_STORE']},
        'deliveryType': {'type': 'string', 'enum': ['STANDARD', 'PRIORITY'], 'nullable': True},
        'isIntercity': {'type': 'boolean'},
        'deliveryFee': _s('', '15', True), 'intercityFee': _s('', '0', True),
        'deliveredAt': {'type': 'string', 'format': 'date-time', 'nullable': True},
        'destCity': _s('', 'La Paz', True)}}
    SC['AdminOrderPaymentDto'] = {'type': 'object', 'required': ['id', 'status'], 'properties': {
        'id': {'type': 'string'},
        'status': {'type': 'string', 'enum': ['AWAITING_PAYMENT', 'PAID', 'EXPIRED', 'CANCELLED', 'PARTIALLY_REFUNDED', 'REFUNDED']},
        'totalAmount': _s('', '216', True),
        'paidAt': {'type': 'string', 'format': 'date-time', 'nullable': True},
        'qrExpiresAt': {'type': 'string', 'format': 'date-time', 'nullable': True}}}
    SC['AdminOrderRowDto'] = {'type': 'object',
        'required': ['id', 'createdAt', 'totalAmount', 'quantity', 'deliveryStatus', 'paymentStatus'],
        'properties': {
            'id': {'type': 'string', 'example': '98440abc-1b2c-4d5e-8f90-1a2b3c4d5e6f'},
            'createdAt': {'type': 'string', 'format': 'date-time'},
            'totalAmount': _s('', '200'),
            'quantity': {'type': 'integer', 'example': 1},
            'size': _s('', 'M', True),
            'serviceFeeAmount': _s('', '1', True),
            'deliveryStatus': {'type': 'string', 'enum': ['AWAITING_STORE', 'READY_FOR_PICKUP', 'ASSIGNED', 'PICKED_UP', 'AT_WAREHOUSE', 'WITH_CARRIER', 'AT_DEST_CITY', 'IN_TRANSIT', 'DELIVERED', 'FAILED_DELIVERY', 'RETURNED_TO_STORE']},
            'paymentStatus': {'type': 'string', 'enum': ['AWAITING_QR', 'HELD_IN_ESCROW', 'PROCESSING_PAYOUT', 'RELEASED_TO_SELLER', 'REFUNDED', 'DISPUTED']},
            'confirmationDeadline': {'type': 'string', 'format': 'date-time', 'nullable': True},
            'paymentIntentId': _s('', None, True),
            'shipmentId': _s('', None, True),
            'product': dict(_ref('AdminOrderProductDto'), nullable=True),
            'seller': dict(_ref('AdminOrderSellerDto'), nullable=True),
            'buyer': dict(_ref('AdminOrderBuyerDto'), nullable=True),
            'shipment': dict(_ref('AdminOrderShipmentDto'), nullable=True),
            'paymentIntent': dict(_ref('AdminOrderPaymentDto'), nullable=True),
            'openTicketId': _s('Disputa abierta de la orden (null si no hay)', None, True),
        }}
    SC['AdminOrderPageDto'] = {'type': 'object', 'required': ['data', 'total', 'page', 'limit'], 'properties': {
        'data': {'type': 'array', 'items': _ref('AdminOrderRowDto')},
        'total': {'type': 'integer'}, 'page': {'type': 'integer'}, 'limit': {'type': 'integer'}}}
    P['/admin/orders'] = {'get': _op(
        'Admin_listOrders', 'Buscar órdenes', 'Admin', _BEARER + ' y rol `ADMIN`.',
        params=[_param('q', {'type': 'string', 'description': 'Código (#JST-…, id o sus primeros caracteres), id del pago o del envío, correo/celular del comprador o la tienda, nombre de la tienda'}),
                _param('status', {'type': 'string', 'enum': ['AWAITING_STORE', 'READY_FOR_PICKUP', 'ASSIGNED', 'PICKED_UP', 'AT_WAREHOUSE', 'WITH_CARRIER', 'AT_DEST_CITY', 'IN_TRANSIT', 'DELIVERED', 'FAILED_DELIVERY', 'RETURNED_TO_STORE']}),
                _param('paymentStatus', {'type': 'string', 'enum': ['AWAITING_QR', 'HELD_IN_ESCROW', 'PROCESSING_PAYOUT', 'RELEASED_TO_SELLER', 'REFUNDED', 'DISPUTED']}),
                _param('sellerId', {'type': 'string'}),
                _param('buyerId', {'type': 'string'}),
                _param('from', {'type': 'string', 'example': '2026-10-01'}),
                _param('to', {'type': 'string', 'example': '2026-10-31'}),
                _param('payoutFailed', {'type': 'boolean', 'description': 'Solo órdenes con el pago a la tienda fallido'}),
                _param('page', {'type': 'integer', 'minimum': 1}),
                _param('limit', {'type': 'integer', 'minimum': 1, 'maximum': 100})],
        resp='AdminOrderPageDto')}
    detail = json.loads(json.dumps(SC['OrderDetailDto']))
    detail['description'] = 'GET /orders/:id (sin el QR de pago ni el PIN) + disputas de la orden'
    detail['properties']['tickets'] = {'type': 'array', 'description': 'Disputas de la orden, la más reciente primero',
                                       'items': _ref('SupportTicketEntity')}
    detail['required'] = list(detail.get('required', [])) + ['tickets']
    SC['AdminOrderDetailDto'] = detail
    P['/admin/orders/{id}'] = {'get': _op(
        'Admin_getOrder', 'Detalle de una orden (admin)', 'Admin', _BEARER + ' y rol `ADMIN`.',
        params=[_path_param('id')], resp='AdminOrderDetailDto')}

    # §8 Admin: bajar o restituir una publicación.
    SC['AdminProductStatusDto'] = {'type': 'object', 'required': ['status', 'reason'], 'properties': {
        'status': {'type': 'string', 'enum': ['BANNED', 'ACTIVE'], 'description': 'BANNED baja la publicación; ACTIVE la restituye (solo desde BANNED)'},
        'reason': _s('Motivo (5–500), se le envía a la tienda', 'Las fotos muestran un número de contacto')}}
    _add(SC, 'ProductWithSubcategoryDto', {
        'moderationReason': _s('Motivo de la baja o restitución (PATCH /admin/products/:id/status)', None, True)})
    P['/admin/products/{id}/status'] = {'patch': _op(
        'Admin_setProductStatus', 'Bajar o restituir una publicación', 'Admin', _BEARER + ' y rol `ADMIN`.',
        params=[_path_param('id')], body='AdminProductStatusDto', resp='ProductWithSubcategoryDto',
        desc='Restituir deja ACTIVE si la tienda cumple (KYC, banco, cupo); si no, PAUSED.')}

    # §9 Compartir.
    SC['ShareConfigDto'] = {'type': 'object', 'required': ['enabled', 'iosAppIds'], 'properties': {
        'enabled': {'type': 'boolean', 'description': 'false: no mostrar «Compartir»'},
        'baseUrl': _s('', 'https://jota.bo', True),
        'productUrlTemplate': _s('Reemplazar {productId}', 'https://jota.bo/p/{productId}', True),
        'storeUrlTemplate': _s('Reemplazar {sellerId}', 'https://jota.bo/t/{sellerId}', True),
        'androidPackage': _s('', None, True),
        'androidStoreUrl': _s('', None, True),
        'iosAppIds': {'type': 'array', 'items': {'type': 'string'}},
        'iosStoreUrl': _s('', None, True)}}
    P['/config/share'] = {'get': _op(
        'ShareConfig_share', 'Enlaces para compartir productos y tiendas', 'Config', 'público (sin token).',
        resp='ShareConfigDto')}


def _patch_payout(spec, SC):
    """Pago a la tienda fallido (back 2026-10-22, no estaba en la guía): campos
    `payout*` en las órdenes y `POST /admin/orders/{id}/payout/retry`."""
    props = {
        'payoutAttempt': {'type': 'integer', 'example': 1,
                          'description': 'Intento del pago a la tienda (sube solo tras un rechazo del banco)'},
        'payoutFailedAt': {'type': 'string', 'format': 'date-time', 'nullable': True,
                           'description': 'El pago a la tienda falló: la orden queda HELD_IN_ESCROW hasta que la tienda corrija su cuenta o el admin lo reintente'},
        'payoutFailureCode': {'type': 'string', 'enum': ['NO_BANK_ACCOUNT', 'REJECTED', 'GATEWAY_ERROR'], 'nullable': True},
        'payoutFailureReason': {'type': 'string', 'nullable': True},
    }
    for n in ('OrderTicketEntity', 'OrderDetailDto', 'PurchaseListItemDto', 'SaleListItemDto', 'IntentOrderDto'):
        _add(SC, n, props)
    spec['paths']['/admin/orders/{id}/payout/retry'] = {'post': _op(
        'Admin_retryPayout', 'Reintentar el pago a la tienda de una orden con el pago fallido', 'Admin',
        _BEARER + ' y rol `ADMIN`.', params=[_path_param('id')], resp='MessageResponseDto',
        desc='Solo órdenes HELD_IN_ESCROW con `payoutFailedAt`. REJECTED → intento nuevo; GATEWAY_ERROR → misma clave '
             '(revisar antes la pasarela); NO_BANK_ACCOUNT → se envía cuando la tienda carga su cuenta.')}


def patch(spec):
    # 2026-10-22: openapi.json real del back (234 operaciones, bajado de
    # /api/docs-json) ya trae la guía del 15-10 y el pago fallido a la tienda.
    # _patch_2026_10_15 y _patch_payout quedan solo como referencia.
    return

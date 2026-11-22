#!/usr/bin/env python3
"""Genera los DTOs, el catálogo de endpoints y las APIs tipadas de JOTA v4.

Entrada: openapi.json (Swagger v3.0 del backend) + inferred.py (esquemas que el
Swagger no documenta; en v4 está vacío porque las 226 operaciones declaran su respuesta). Salida: out/lib/core/network/...
"""
import json, os, re, shutil
import inferred

ROOT = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(ROOT, '..', '..', 'lib', 'core', 'network')
spec = json.load(open(os.path.join(ROOT, 'openapi.json')))
SC = spec['components']['schemas']
for k, v in inferred.SCHEMAS.items():
    SC[k] = v
if hasattr(inferred, 'patch'):
    inferred.patch(spec)

HEADER = ('// GENERADO por tool/gen (openapi del back, 2026-10-22). No editar a mano:\n'
          '// regenerar si cambia el backend.\n')

# ───────────────────────── operaciones ─────────────────────────
OPS = []
for path, item in spec['paths'].items():
    for method, op in item.items():
        if method not in ('get', 'post', 'patch', 'delete', 'put'):
            continue
        OPS.append(dict(method=method, path=path, op=op, id=op['operationId']))


def resp_of(o):
    """'X' | '[X]' | 'json' | None"""
    if o['id'] in inferred.RESPONSES:
        return inferred.RESPONSES[o['id']]
    for code, r in o['op'].get('responses', {}).items():
        if not code.startswith('2'):
            continue
        c = r.get('content')
        if not c:
            continue
        sch = list(c.values())[0].get('schema') or {}
        if '$ref' in sch:
            return sch['$ref'].split('/')[-1]
        if sch.get('type') == 'array' and '$ref' in sch.get('items', {}):
            return '[' + sch['items']['$ref'].split('/')[-1] + ']'
        return 'json'
    return None


def body_of(o):
    rb = o['op'].get('requestBody')
    if not rb:
        return None, False
    ct, c = list(rb['content'].items())[0]
    sch = c['schema']
    name = sch['$ref'].split('/')[-1] if '$ref' in sch else None
    return name, ct.startswith('multipart')


# ───────────────────────── dominios ─────────────────────────
DOMAIN_OF_PREFIX = {
    'Addresses': 'account', 'Users': 'account', 'Favorites': 'account', 'Devices': 'account', 'Auth': 'auth', 'Storage': 'storage',
    'Categories': 'catalog', 'Products': 'catalog', 'Offers': 'catalog', 'Home': 'featured', 'Analytics': 'featured',
    'Stores': 'store', 'Staff': 'store', 'Payments': 'store',
    'Orders': 'orders', 'Cart': 'orders', 'PaymentIntents': 'orders', 'AdminPaymentIntents': 'orders',
    'Delivery': 'delivery', 'DeliveryAdmin': 'delivery',
    'Featured': 'featured', 'FeaturedAdmin': 'featured',
    'Notifications': 'notifications', 'Chat': 'chat', 'Support': 'support', 'Reviews': 'reviews',
    'Admin': 'admin', 'Health': 'common',
    # v4 (2026-10-14): zonas, depósito, rutas, custodia QR, planes, identidad.
    'DeliveryZones': 'logistics', 'AdminDeliveryZones': 'logistics', 'MapsConfig': 'logistics',
    'RiderRuns': 'logistics', 'Handoff': 'logistics', 'WarehouseOperator': 'logistics', 'AdminLogistics': 'logistics',
    'PlansPublic': 'plans', 'MySubscription': 'plans', 'AdminPlans': 'plans',
    'Identity': 'identity', 'AdminIdentity': 'identity', 'RiderApplication': 'identity',
    # 2026-10-15/22: enlaces para compartir, cambio de correo/celular y
    # órdenes del admin (buscador, detalle, moderación, reintento de pago).
    'ShareConfig': 'catalog', 'Share': 'catalog', 'ContactChange': 'account', 'AdminOrders': 'admin',
}
DOMAIN_DOC = {
    'common': 'Tipos compartidos por varios módulos (errores, órdenes, envíos, QR, productos).',
    'auth': 'Auth: registro, login, 2FA, KYC.', 'account': 'Cuenta: `/users/me`, direcciones.',
    'storage': 'Subida de archivos.', 'catalog': 'Catálogo: categorías, productos, ofertas.',
    'store': 'Tienda: perfil, plan, banco, encargados, catálogo público, payouts.',
    'orders': 'Compras: carrito, checkout, órdenes, QR y pagos vencidos.',
    'delivery': 'Reparto: repartidores, envíos, tarifas.', 'featured': 'Destacados, vistas y portada.',
    'notifications': 'Notificaciones.', 'chat': 'Chat.', 'support': 'Soporte y disputas.',
    'reviews': 'Reseñas.', 'admin': 'Administración.',
    'logistics': 'Logística v4: zonas, mapas, depósitos, rutas, custodia QR y rastreo.',
    'plans': 'Planes de suscripción v4: planes, opciones, beneficios y mi suscripción.',
    'identity': 'Identidad (rostro + carnet) y solicitudes de repartidor.',
}

refs_cache = {}


def refs_in(schema):
    out = set()

    def walk(x):
        if isinstance(x, dict):
            if '$ref' in x:
                out.add(x['$ref'].split('/')[-1])
            for v in x.values():
                walk(v)
        elif isinstance(x, list):
            for v in x:
                walk(v)
    walk(schema)
    return out


usage = {n: set() for n in SC}
request_schemas = set()
for o in OPS:
    dom = DOMAIN_OF_PREFIX[o['id'].split('_')[0]]
    roots = set()
    b, mp = body_of(o)
    if b:
        roots.add(b)
        request_schemas.add(b)
    r = resp_of(o)
    if r and r != 'json':
        roots.add(r.strip('[]'))
    # cierre transitivo
    seen = set()
    stack = list(roots)
    while stack:
        n = stack.pop()
        if n in seen or n not in SC:
            continue
        seen.add(n)
        stack.extend(refs_in(SC[n]))
    for n in seen:
        usage[n].add(dom)

MULTIPART = {'KycUploadBody', 'UploadSingleBody', 'UploadMultipleBody', 'UploadIdentityBody'}
SKIP = MULTIPART


def domain_of(name):
    d = usage.get(name) or set()
    if len(d) == 1:
        return next(iter(d))
    return 'common'


# ───────────────────────── tipos ─────────────────────────
ENUM_BY_VALUES = {
    ('LA_PAZ', 'COCHABAMBA', 'SANTA_CRUZ', 'ORURO', 'POTOSI', 'TARIJA', 'CHUQUISACA', 'BENI', 'PANDO'): 'BolivianDepartment',
    ('FRECUENTE', 'ACTIVO', 'DESTACADO', 'PREMIUM'): 'BuyerTier',
    ('PARTICULAR', 'SEGUNDA_MANO', 'OFICIAL'): 'SubscriptionTier',
    ('UNVERIFIED', 'PENDING', 'APPROVED', 'REJECTED', 'MANUAL_REVIEW'): 'KycStatus',
    ('PENDING_VERIFICATION', 'ACTIVE', 'SUSPENDED', 'BANNED'): 'AccountStatus',
    ('AWAITING_STORE', 'READY_FOR_PICKUP', 'ASSIGNED', 'PICKED_UP', 'WITH_CARRIER', 'AT_DEST_CITY', 'IN_TRANSIT', 'DELIVERED', 'FAILED_DELIVERY', 'RETURNED_TO_STORE'): 'DeliveryStatus',
    ('AWAITING_STORE', 'READY_FOR_PICKUP', 'ASSIGNED', 'PICKED_UP', 'AT_WAREHOUSE', 'WITH_CARRIER', 'AT_DEST_CITY', 'IN_TRANSIT', 'DELIVERED', 'FAILED_DELIVERY', 'RETURNED_TO_STORE'): 'DeliveryStatus',
    ('AT_WAREHOUSE', 'AT_DEST_CITY'): 'DeliveryStatus', ('WITH_CARRIER',): 'DeliveryStatus',
    ('AWAITING_QR', 'HELD_IN_ESCROW', 'PROCESSING_PAYOUT', 'RELEASED_TO_SELLER', 'REFUNDED', 'DISPUTED'): 'PaymentStatus',
    ('ACTIVE', 'PAUSED', 'BANNED'): 'ProductStatus', ('ACTIVE', 'PAUSED'): 'ProductStatus',
    ('PERCENTAGE', 'FIXED_AMOUNT'): 'OfferDiscountType',
    ('ACTIVE', 'EXPIRED', 'SOLD_OUT', 'CANCELLED'): 'OfferStatus',
    ('CHECKOUT', 'FEATURED'): 'PaymentPurpose', ('CHECKOUT', 'FEATURED', 'SUBSCRIPTION'): 'PaymentPurpose',
    ('AWAITING_PAYMENT', 'PAID', 'EXPIRED', 'CANCELLED', 'PARTIALLY_REFUNDED', 'REFUNDED'): 'IntentStatus',
    ('CONSULTA_NUEVA', 'POR_CONCRETAR', 'VENTA_CONCLUIDA', 'CERRADO_DISPUTA'): 'ChatStage',
    ('BUYER', 'SELLER', 'STAFF', 'AUTO_REPLY', 'SYSTEM'): 'MessageKind',
    ('PICKUP', 'DROPOFF'): 'ShipmentLeg',
    ('ORDER', 'REVIEW'): 'SupportEntityType', ('ORDER', 'REVIEW', 'PAYMENT'): 'SupportEntityType',
    # 2026-10-15: «Otro problema» (GENERAL) y moderación del admin.
    ('ORDER', 'REVIEW', 'GENERAL'): 'SupportEntityType', ('ORDER', 'REVIEW', 'PAYMENT', 'GENERAL'): 'SupportEntityType',
    ('ACCOUNT', 'PAYOUT', 'RIDER', 'OTHER'): 'SupportTopic',
    ('BANNED', 'ACTIVE'): 'ProductStatus',
    ('NO_BANK_ACCOUNT', 'REJECTED', 'GATEWAY_ERROR'): 'PayoutFailureCode',
    ('OPEN', 'IN_PROGRESS', 'RESOLVED', 'CLOSED'): 'SupportTicketStatus',
    ('PRODUCT', 'STORE'): 'FeaturedTarget',
    ('ANDROID', 'IOS', 'WEB'): 'DevicePlatform',
    ('AWAITING_PAYMENT', 'SCHEDULED', 'ACTIVE', 'EXPIRED', 'CANCELLED'): 'PlacementStatus',
    ('STANDARD', 'PRIORITY'): 'DeliveryType',
    # v4 (2026-10-14)
    ('PRIORITY', 'STANDARD'): 'RiderType',
    ('NONE', 'MONTHLY', 'ANNUAL'): 'BillingPeriod',
    ('PENDING_PAYMENT', 'ACTIVE', 'GRACE', 'EXPIRED', 'CANCELLED'): 'SellerSubscriptionStatus',
    ('ACTIVE', 'GRACE'): 'SellerSubscriptionStatus',
    ('AVAILABLE', 'USED', 'REVOKED'): 'FeaturedCreditStatus',
    ('EARNINGS_REPORT', 'FEATURED_EVERY_SALES', 'LIVES_WITHOUT_VERIFICATION'): 'PlanBenefitCode',
    ('SELLER', 'RIDER'): 'IdentityPurpose',
    ('PENDING', 'PROCESSING', 'MANUAL_REVIEW', 'APPROVED', 'REJECTED'): 'IdentityStatus',
    ('APPROVED', 'REJECTED'): 'IdentityStatus', ('APPROVED',): 'IdentityStatus',
    ('DRAFT', 'SUBMITTED', 'NEEDS_CHANGES', 'APPROVED', 'REJECTED'): 'RiderApplicationStatus',
    ('PICKUP', 'DELIVERY', 'PRIORITY'): 'RunType',
    ('PLANNED', 'ASSIGNED', 'IN_PROGRESS', 'COMPLETED', 'CANCELLED'): 'RunStatus',
    ('STORE_PICKUP', 'WAREHOUSE', 'BUYER_DROPOFF'): 'StopType',
    ('PENDING', 'ARRIVED', 'DONE', 'FAILED', 'SKIPPED'): 'StopStatus',
    ('QR', 'PIN', 'MANUAL'): 'HandoffMethod',
    ('STORE_PICKUP', 'WAREHOUSE_RECEIVED', 'LOADED_FOR_DELIVERY', 'DELIVERED'): 'HandoffAction',
    ('STORE_PICKUP', 'WAREHOUSE_RECEIVED', 'LOADED_FOR_DELIVERY', 'DISPATCHED_TO_CARRIER', 'DEST_WAREHOUSE_RECEIVED', 'DELIVERED', 'DELIVERY_FAILED', 'RETURNED_TO_WAREHOUSE'): 'CustodyEventType',
    ('DISPATCH_TO_CARRIER', 'DELIVERY_RUN', 'WAITING_PACKAGES'): 'InventoryNextStep',
    ('MAPBOX', 'LOCAL'): 'MapsProvider',
}
ENUM_OVERRIDE = {('RecordViewDto', 'type'): 'ViewTarget'}

MONEY_NAMES = {'price', 'amount', 'totalAmount', 'itemsAmount', 'deliveryAmount', 'deliveryFee', 'intercityFee',
               'discountValue', 'monthlyCost', 'annualCost', 'commissionPercentage', 'monthlySpentAmount',
               'refundedAmount', 'fee', 'shippingFee', 'extraDeliveryFee', 'pricePerDay', 'fundsInEscrow',
               'deliveryFees', 'total', 'collectedFees', 'totalFees', 'netAmount', 'unitPrice', 'lineTotal',
               'totalFee',
               # Delivery prioritario y ganancias (2026-10-06).
               'priorityFee', 'priorityFees', 'fees', 'costPrice', 'unitNet', 'unitProfit', 'marginPercent',
               'unitCost', 'costAmount', 'profit', 'grossSales', 'commission', 'netWithoutCost',
               # Decimal de coordenadas: string en la respuesta → double.
               'lat', 'lng', 'pickupLat', 'pickupLng', 'dropoffLat', 'dropoffLng',
               # v4: tarifa de servicio y precio congelado de la suscripción.
               'serviceFee', 'serviceFeeAmount', 'priceSnapshot', 'commissionSnapshot'}
DOUBLE_NUM = {'lat', 'lng', 'pickupLat', 'pickupLng', 'averageRating', 'amount', 'amountToRefund', 'discountValue',
              'price', 'fee', 'shippingFee', 'extraDeliveryFee', 'pricePerDay', 'commissionPercentage', 'monthlyCost',
              'annualCost', 'avgResponseTimeSec', 'messagesPerActiveHour', 'repliesPerActiveHour',
              'priorityFee', 'costPrice',
              # v4
              'faceMatchScore', 'livenessScore', 'speed', 'heading', 'accuracy', 'distanceM', 'serviceFeePerProduct'}
SCALAR_STRING = {'description', 'receptionFrom', 'receptionTo', 'fallbackPlanId', 'riderId'}
SCALAR_INT = {'salesLimitPerPeriod', 'activeProductsLimit', 'featuredEverySales'}
DATE_NAME = re.compile(r'(At|Deadline|Until)$|^expirationDate$')
RENAME = {'required': 'requiredFields', '_count': 'counts'}


class T:
    def __init__(self, kind, dart=None, inner=None, money=False):
        self.kind, self.dart, self.inner, self.money = kind, dart, inner, money

    def decl(self):
        if self.kind == 'list':
            return f'List<{self.inner.decl()}>'
        return self.dart


def type_of(owner, pname, p):
    if 'allOf' in p:
        return T('ref', p['allOf'][0]['$ref'].split('/')[-1])
    if '$ref' in p:
        return T('ref', p['$ref'].split('/')[-1])
    if 'oneOf' in p:
        if pname in MONEY_NAMES:
            return T('double', 'double', money=True)
        return T('dyn', 'Object?')
    ty = p.get('type')
    if ty == 'array':
        it = p.get('items', {})
        if pname == 'roles':
            return T('list', inner=T('string', 'String'))
        if it.get('type') == 'object' and '$ref' not in it:
            return T('list', inner=T('json', 'Json'))
        return T('list', inner=type_of(owner, pname, it))
    if (owner, pname) in ENUM_OVERRIDE:
        return T('enum', ENUM_OVERRIDE[(owner, pname)])
    if ty == 'string':
        if 'enum' in p:
            e = ENUM_BY_VALUES.get(tuple(p['enum']))
            if owner == 'SupportTicketEntity' and pname == 'entityType':
                e = None
            if e:
                return T('enum', e)
            return T('string', 'String')
        if pname == 'department' or pname.endswith('Department'):
            return T('enum', 'BolivianDepartment')
        if p.get('format') == 'date-time' or DATE_NAME.search(pname):
            return T('date', 'DateTime')
        if p.get('x-money') or pname in MONEY_NAMES:
            return T('double', 'double', money=True)
        if p.get('format') == 'binary':
            return T('dyn', 'Object?')
        return T('string', 'String')
    if ty in ('number', 'integer'):
        if ty == 'number' and pname in DOUBLE_NUM:
            return T('double', 'double')
        return T('int', 'int')
    if ty == 'boolean':
        return T('bool', 'bool')
    if ty == 'object':
        if pname == 'maxSlots':
            return T('int', 'int')
        # v4: NestJS documenta `number | null` y `string | null` como
        # `type: object` + `nullable`. Se deduce el tipo del ejemplo o del nombre.
        if 'properties' not in p and 'additionalProperties' not in p:
            ex = p.get('example')
            if p.get('format') == 'uuid' or isinstance(ex, str) or pname in SCALAR_STRING:
                return T('string', 'String')
            if isinstance(ex, (int, float)) and not isinstance(ex, bool) or pname in SCALAR_INT:
                if pname in MONEY_NAMES:
                    return T('double', 'double', money=True)
                if pname in DOUBLE_NUM or isinstance(ex, float):
                    return T('double', 'double')
                return T('int', 'int')
        return T('json', 'Json')
    return T('dyn', 'Object?')


def camel(name):
    if re.fullmatch(r'[A-Z0-9_]+', name):
        parts = name.lower().split('_')
        return parts[0] + ''.join(x.title() for x in parts[1:])
    return RENAME.get(name, name)


def from_expr(t, raw, nullable):
    k = t.kind
    if k == 'string':
        return f'asStringOrNull({raw})' if nullable else f'asString({raw})'
    if k == 'int':
        return f'_intN({raw})' if nullable else f'asInt({raw})'
    if k == 'double':
        return f'_dblN({raw})' if nullable else f'asDouble({raw})'
    if k == 'bool':
        return f'_boolN({raw})' if nullable else f'asBool({raw})'
    if k == 'date':
        return f'asDate({raw})' if nullable else f'_date({raw})'
    if k == 'enum':
        return (f'enumFromApiOrNull({t.dart}.values, {raw})' if nullable
                else f'enumFromApi({t.dart}.values, {raw}, {t.dart}.values.first)')
    if k == 'ref':
        return (f'{raw} is Map ? {t.dart}.fromJson(asJson({raw})) : null' if nullable
                else f'{t.dart}.fromJson(asJson({raw}))')
    if k == 'json':
        return f'asJsonOrNull({raw})' if nullable else f'asJson({raw})'
    if k == 'dyn':
        return raw
    if k == 'list':
        it = t.inner
        if it.kind == 'string':
            body = f'asStringList({raw})'
        elif it.kind == 'ref':
            body = f'[for (final e in asJsonList({raw})) {it.dart}.fromJson(e)]'
        elif it.kind == 'json':
            body = f'asJsonList({raw})'
        else:
            body = f'[for (final e in _list({raw})) {from_expr(it, "e", False)}]'
        return f'{raw} is List ? {body} : null' if nullable else body
    raise ValueError(k)


def to_expr(t, v, nullable):
    """Expresión JSON. Si nullable, `v` puede ser null (no promovido)."""
    k = t.kind
    if k in ('string', 'int', 'bool', 'json', 'dyn'):
        return v
    if k == 'double':
        return f'_money({v})' if t.money else v
    if k == 'date':
        return f'_dateOut({v})'
    if k == 'enum':
        return f'{v}?.api' if nullable else f'{v}.api'
    if k == 'ref':
        return f'{v}?.toJson()' if nullable else f'{v}.toJson()'
    if k == 'list':
        it = t.inner
        if it.kind in ('string', 'int', 'bool', 'json', 'dyn') or (it.kind == 'double' and not it.money):
            return v
        inner = to_expr(it, 'e', False)
        return f'{v}?.map((e) => {inner}).toList()' if nullable else f'[for (final e in {v}) {inner}]'
    raise ValueError(k)


def doc(text, indent=''):
    if not text:
        return ''
    lines = []
    for ln in str(text).strip().split('\n'):
        ln = ln.rstrip()
        lines.append(f'{indent}///' + (' ' + ln if ln else ''))
    return '\n'.join(lines) + '\n'


EXTRAS = {
    'ApiErrorResponseDto': '''
  /// `message` como texto (si es un array de validación, unido por saltos de línea).
  String get text => message is List ? (message as List).join('\\n') : '${message ?? error ?? 'Error'}';
''',
    'HomeFeaturedItemDto': '''
  /// `type == 'stores'`: el ítem es una tienda (`id` = SellerProfile.id).
  bool get isStore => storeName != null && title == null;
''',
}


def gen_class(name, s):
    is_req = name in request_schemas
    props = s.get('properties', {})
    req = set(s.get('required', []))
    out = []
    d = s.get('description', '')
    inf = s.get('x-inferred')
    head = d
    if inf:
        head += ('\n\n**Inferido**: el Swagger no documenta esta respuesta; '
                 + ('forma confirmada con la API en vivo.' if inf == 'observado'
                    else 'se dedujo de la descripción del endpoint y la documentación v2. Validar al integrar.'))
    if is_req:
        head = (head + '\n\n' if head else '') + 'Body de request: `toJson` omite los campos nulos.'
    out.append(doc(head))
    out.append(f'class {name} {{\n')
    fields = []
    for pn, p in props.items():
        t = type_of(name, pn, p)
        nullable = (pn not in req) or bool(p.get('nullable')) or t.kind == 'dyn'
        fields.append((pn, camel(pn), t, nullable, p))
    nullable_fields = [pn for pn, dn, t, nl, p in fields if p.get('nullable')] if is_req else []
    # constructor
    if fields:
        out.append(f'  const {name}({{\n')
        for pn, dn, t, nl, p in fields:
            out.append(f'    {"" if nl else "required "}this.{dn},\n')
        if nullable_fields:
            out.append('    this.nullFields = const {},\n')
        out.append('  });\n\n')
    else:
        out.append(f'  const {name}();\n\n')
    if not is_req:
        out.append(f'  factory {name}.fromJson(Json json) => {name}(\n')
        for pn, dn, t, nl, p in fields:
            raw = "json['" + pn + "']"
            out.append(f"        {dn}: {from_expr(t, raw, nl)},\n")
        out.append('      );\n\n')
    for pn, dn, t, nl, p in fields:
        pd = p.get('description', '')
        ex = p.get('example')
        if t.money:
            pd = (pd + ' ' if pd else '') + '(Decimal: llega como string.)'
        if ex is not None and not isinstance(ex, (dict, list)) and t.kind not in ('ref',):
            pd = (pd.rstrip() + ('' if pd.rstrip().endswith(('.', ')')) else '.') + ' ' if pd else '') + f'Ej.: `{ex}`.'
        out.append(doc(pd, '  '))
        decl = t.decl()
        if nl and not decl.endswith('?'):
            decl += '?'
        out.append(f'  final {decl} {dn};\n')
    if nullable_fields:
        out.append(doc('Campos que se mandan como `null` explícito (el backend lo usa para borrar): '
                       + ', '.join(f'`{x}`' for x in nullable_fields) + '.', '  '))
        out.append('  final Set<String> nullFields;\n')
    out.append('\n  Json toJson() => {\n')
    for pn, dn, t, nl, p in fields:
        key = f"'{pn}'"
        if is_req and nl:
            vv = f'{dn}!' if (t.kind in ('enum', 'ref') or (t.kind == 'list' and to_expr(t, 'x', False) != 'x')) else dn
            if pn in nullable_fields:
                out.append(f'        if ({dn} != null) {key}: {to_expr(t, vv, False)} else if (nullFields.contains({key})) {key}: null,\n')
            else:
                out.append(f'        if ({dn} != null) {key}: {to_expr(t, vv, False)},\n')
        else:
            out.append(f'        {key}: {to_expr(t, dn, nl)},\n')
    out.append('      };\n')
    if name in EXTRAS:
        out.append(EXTRAS[name])
    out.append('}\n')
    return ''.join(out)


def gen_dtos():
    d = os.path.join(OUT, 'dto')
    os.makedirs(d, exist_ok=True)
    by_dom = {}
    for name, s in SC.items():
        if name in SKIP:
            continue
        by_dom.setdefault(domain_of(name), []).append(name)
    order = ['common', 'auth', 'account', 'storage', 'catalog', 'store', 'orders', 'delivery', 'featured',
             'notifications', 'chat', 'support', 'reviews', 'admin', 'logistics', 'plans', 'identity']
    lib = [HEADER, '''//
// DTOs del backend JOTA v4: exactamente lo que manda y recibe la API.
// - Montos (`Decimal`) llegan como string → `double`; `toJson` los vuelve a
//   escribir como string ("5500.5", "200").
// - Fechas ISO-8601 UTC → `DateTime` (hora local). Una fecha obligatoria que
//   falte se lee como epoch (1970) para no romper el parseo.
// - Enums SCREAMING_SNAKE ↔ enums de la app (`enum_codec.dart`).
// - v4 documenta todas las respuestas: no queda ningún esquema inferido.
//
// La app los usa hoy como fuente del mock: `lib/core/mock/fixtures` (JSON con
// la forma del backend) → `X.fromJson` → `network/mappers` → modelos de la app.
library;

import '../../constants/app_enums.dart';
import '../../constants/enum_codec.dart';
import '../json_utils.dart';

export '../json_utils.dart' show Json;

''']
    for dom in order:
        if dom in by_dom:
            lib.append(f"part '{dom}.dart';\n")
    lib.append('''
// ── helpers de parseo ──
int? _intN(dynamic v) => v == null ? null : asInt(v);
double? _dblN(dynamic v) => v == null ? null : asDouble(v);
bool? _boolN(dynamic v) => v is bool ? v : null;
DateTime _date(dynamic v) => asDate(v) ?? DateTime.fromMillisecondsSinceEpoch(0);
List<dynamic> _list(dynamic v) => v is List ? v : const [];
String? _dateOut(DateTime? v) => v?.toUtc().toIso8601String();

/// Monto como lo manda el backend: `5500.5` → "5500.5", `200.0` → "200".
String? _money(double? v) {
  if (v == null) return null;
  return v == v.truncateToDouble() ? v.toInt().toString() : v.toString();
}

/// Igual que el backend: monto `Decimal` como string.
String moneyToApi(double v) => _money(v)!;
''')
    counts = {}
    for dom in order:
        if dom not in by_dom:
            continue
        parts = [HEADER, f"part of 'dto.dart';\n\n// {DOMAIN_DOC[dom]}\n"]
        for name in sorted(by_dom[dom], key=lambda n: (n in request_schemas, n)):
            parts.append('\n' + gen_class(name, SC[name]))
        open(os.path.join(d, f'{dom}.dart'), 'w').write(''.join(parts))
        counts[dom] = len(by_dom[dom])
    parts_txt = ''.join(open(os.path.join(d, f'{x}.dart')).read() for x in counts)
    lib_txt = ''.join(lib)
    for h in ['_intN', '_dblN', '_boolN', '_list', '_dateOut']:
        if h + '(' not in parts_txt:
            lib_txt = re.sub(r'\n[^\n]* ' + h + r'\(dynamic v\)[^\n]*', '', lib_txt) if h != '_dateOut' else lib_txt
    open(os.path.join(d, 'dto.dart'), 'w').write(lib_txt)
    return counts


# ───────────────────────── endpoints + APIs ─────────────────────────
def lc(s):
    return s[0].lower() + s[1:]


def snake(s):
    return re.sub(r'(?<!^)(?=[A-Z])', '_', s).lower()


def access_of(op):
    desc = op.get('description', '')
    m = re.search(r'\*\*Acceso:\*\*\s*(.+)', desc)
    if m:
        return m.group(1).strip()
    return 'requiere `Authorization: Bearer <accessToken>`.' if op.get('security') else 'público (sin token).'


def path_params(o):
    return [p for p in o['op'].get('parameters', []) if p['in'] == 'path']


def query_params(o):
    return [p for p in o['op'].get('parameters', []) if p['in'] == 'query']


def header_params(o):
    seen, out = set(), []
    for p in o['op'].get('parameters', []):
        if p['in'] == 'header' and p['name'].lower() not in seen:
            seen.add(p['name'].lower())
            out.append(p)
    return out


def dart_path(o):
    return re.sub(r'\{(\w+)\}', r'$\1', o['path'])


def ep_name(o):
    pre, rest = o['id'].split('_', 1)
    return lc(pre) + rest[0].upper() + rest[1:]


def gen_endpoints():
    lines = [HEADER, '''//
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
''']
    cur = None
    for o in OPS:
        pre = o['id'].split('_')[0]
        if pre != cur:
            cur = pre
            lines.append(f'  // ── {pre} ' + '─' * max(4, 66 - len(pre)) + '\n')
        op = o['op']
        _, mp = body_of(o)
        flags = []
        if not op.get('security'):
            flags.append('requiresAuth: false')
        if mp:
            flags.append('multipart: true')
        fl = (', ' + ', '.join(flags)) if flags else ''
        lines.append(doc(f"{o['method'].upper()} {o['path']} — {op.get('summary', '')}", '  '))
        pp = path_params(o)
        name = ep_name(o)
        if pp:
            args = ', '.join(f"String {p['name']}" for p in pp)
            lines.append(f"  static ApiEndpoint {name}({args}) => ApiEndpoint(HttpMethod.{o['method']}, '{dart_path(o)}'{fl});\n")
        else:
            lines.append(f"  static const {name} = ApiEndpoint(HttpMethod.{o['method']}, '{o['path']}'{fl});\n")
    lines.append('}\n')
    open(os.path.join(OUT, 'api_endpoints.dart'), 'w').write(''.join(lines))


def qtype(p):
    s = p.get('schema', {})
    if s.get('enum'):
        e = ENUM_BY_VALUES.get(tuple(s['enum']))
        if p['name'] == 'type' and tuple(s['enum']) == ('PRODUCT', 'STORE'):
            e = 'FeaturedTarget'
        if e:
            return e, True
        return 'String', False
    if p['name'] == 'department':
        return 'BolivianDepartment', True
    t = s.get('type')
    return {'number': 'num', 'integer': 'int', 'boolean': 'bool'}.get(t, 'String'), False


def ret_of(r):
    if r is None or r == 'json':
        return 'Json', lambda call: f'asJson({call})'
    if r.startswith('['):
        n = r.strip('[]')
        return f'List<{n}>', lambda call: f'[for (final e in asJsonList({call})) {n}.fromJson(e)]'
    return r, lambda call: f'{r}.fromJson(asJson({call}))'


def gen_apis():
    d = os.path.join(OUT, 'api')
    os.makedirs(d, exist_ok=True)
    groups = {}
    for o in OPS:
        groups.setdefault(o['id'].split('_')[0], []).append(o)
    files = []
    for pre, ops in groups.items():
        cls = pre + 'Api'
        fname = snake(pre) + '_api.dart'
        files.append(fname)
        uses_dio = any(body_of(o)[1] or header_params(o) for o in ops) or True
        body = [HEADER, '''//
// Los notifiers llaman a estos métodos cuando `AppEnv.useApi` es true
// (modo demo apagado en el menú ☰). En modo demo no se usan.

@@IMPORTS@@
''']
        body.append(f'final {lc(cls)}Provider = Provider<{cls}>((ref) => {cls}(ref.watch(apiClientProvider)));\n\n')
        tag = (ops[0]['op'].get('tags') or [pre])[0]
        body.append(f'/// {tag} — {", ".join(sorted(set(o["path"].split("/")[1] for o in ops)))}.\n')
        body.append(f'class {cls} {{\n  {cls}(this._api);\n  final ApiClient _api;\n')
        for o in ops:
            op = o['op']
            rest = o['id'].split('_', 1)[1]
            mname = lc(rest)
            bname, mp = body_of(o)
            r = resp_of(o)
            rtype, wrap = ret_of(r)
            if o['id'] == 'Auth_login':
                rtype, wrap = 'Json', (lambda call: f'asJson({call})')
            pos = [f"String {p['name']}" for p in path_params(o)]
            if bname:
                pos.append('FormData body' if mp else f'{bname} body')
            named = []
            qargs = []
            for p in query_params(o):
                t, is_enum = qtype(p)
                pn = p['name']
                if p.get('required'):
                    named.append(f'required {t} {pn}')
                    qargs.append(f"'{pn}': {pn}{'.api' if is_enum else ''}")
                else:
                    named.append(f'{t}? {pn}')
                    qargs.append(f"'{pn}': {pn}{'?.api' if is_enum else ''}")
            hdrs = header_params(o)
            for h in hdrs:
                named.append(f"required String {lc(re.sub(r'[^A-Za-z0-9]', ' ', h['name']).title().replace(' ', ''))}")
            named.append('Options? options')
            sig = ', '.join(pos + ['{' + ', '.join(named) + '}'])
            ep = f'ApiEndpoints.{ep_name(o)}' + (f"({', '.join(p['name'] for p in path_params(o))})" if path_params(o) else '')
            args = [ep]
            if bname:
                args.append('data: body' if mp else 'data: body.toJson()')
            if qargs:
                args.append('query: {' + ', '.join(qargs) + '}')
            pre_lines = ''
            if hdrs:
                hv = ', '.join(f"'{h['name'].lower()}': {lc(re.sub(r'[^A-Za-z0-9]', ' ', h['name']).title().replace(' ', ''))}" for h in hdrs)
                pre_lines = f'    final opts = options ?? Options();\n    opts.headers = {{...?opts.headers, {hv}}};\n'
                args.append('options: opts')
            else:
                args.append('options: options')
            call = f"await _api.send({', '.join(args)})"
            body.append('\n')
            dd = op.get('summary', '')
            dd += f"\n\n`{o['method'].upper()} {o['path']}` — acceso: {access_of(op)}"
            if r:
                note = ''
                if o['id'] in inferred.RESPONSES:
                    note = ' (inferida)'
                dd += f"\nRespuesta{note}: `{r.strip('[]') + ('[]' if r.startswith('[') else '') if r != 'json' else 'JSON libre'}`."
            if o['id'] == 'Auth_login':
                dd += '\nPuede ser `AuthResponseDto` o `TwoFactorRequiredDto` (si tiene 2FA): ver si trae `tempToken`.'
            if mp and bname:
                props = SC[bname].get('properties', {})
                dd += '\nMultipart: ' + ', '.join(f'`{k}`' for k in props) + '.'
            body.append(doc(dd, '  '))
            if pre_lines:
                body.append(f'  Future<{rtype}> {mname}({sig}) async {{\n{pre_lines}    return {wrap(call)};\n  }}\n')
            else:
                body.append(f'  Future<{rtype}> {mname}({sig}) async => {wrap(call)};\n')
        body.append('}\n')
        txt = ''.join(body)
        code = txt.split('@@IMPORTS@@', 1)[1]
        imps = ["import 'package:dio/dio.dart';", "import 'package:flutter_riverpod/flutter_riverpod.dart';"]
        enum_names = set(ENUM_BY_VALUES.values()) | {'ViewTarget'}
        if any(re.search(r'\b' + e + r'\b', code) for e in enum_names):
            imps.append("import '../../constants/app_enums.dart';")
        if '.api' in code:
            imps.append("import '../../constants/enum_codec.dart';")
        imps += ["import '../api_client.dart';", "import '../api_endpoints.dart';"]
        if re.search(r'\b[A-Z]\w*(Dto|Entity|Body)\b', code):
            imps.append("import '../dto/dto.dart';")
        imps.append("import '../json_utils.dart';")
        txt = txt.replace('@@IMPORTS@@', '\n'.join(imps) + '\n')
        open(os.path.join(d, fname), 'w').write(txt)
    barrel = [HEADER, '''//
/// Capa de red tipada del backend JOTA v4.
///
/// - `api_endpoints.dart`: catálogo de las operaciones (método, ruta, token).
/// - `dto/dto.dart`: DTOs de request y response.
/// - Esta carpeta: una clase por módulo (operationId), un método por endpoint.
library;

export '../api_endpoints.dart';
export '../dto/dto.dart';
''']
    for f in sorted(files):
        barrel.append(f"export '{f}';\n")
    open(os.path.join(d, 'api.dart'), 'w').write(''.join(barrel))
    return files


if __name__ == '__main__':
    for sub in ('dto', 'api'):
        shutil.rmtree(os.path.join(OUT, sub), ignore_errors=True)
    counts = gen_dtos()
    gen_endpoints()
    files = gen_apis()
    print('dtos', counts, sum(counts.values()))
    print('apis', len(files), 'ops', len(OPS))
    # avisos
    for o in OPS:
        if o['method'] in ('patch', 'delete') and query_params(o):
            print('WARN query en', o['method'], o['path'])

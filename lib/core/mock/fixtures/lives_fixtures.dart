import '../../network/dto/lives.dart';

abstract final class LivesFixtures {
  static const viewerNames = <String, String>{
    'demo-viewer-0': 'Micaela V.',
    'demo-viewer-1': 'Daniela M.',
    'demo-viewer-2': 'Andrea R.',
    'demo-viewer-3': 'Claudia L.',
    'demo-viewer-4': 'Valeria C.',
  };
  static const _moda = 'photo-1445205170230-053b83016050';
  static const _belleza = 'photo-1522335789203-aabd1fc54bc9';
  static const _tecnologia = 'photo-1498049794561-7780e7231661';
  static const _replay =
      'https://storage.googleapis.com/gtv-videos-bucket/sample/ForBiggerFun.mp4';

  static String _imagen(String foto) =>
      'https://images.unsplash.com/$foto?w=900&h=1200&fit=crop';

  static const _tiendas = [
    LiveStoreDto(
      id: 'live-laura',
      storeName: 'Laura Martínez · Moda',
      city: 'Santa Cruz',
    ),
    LiveStoreDto(
      id: 'live-pamela',
      storeName: 'Pamela Rojas · JAST Boutique',
      city: 'La Paz',
    ),
    LiveStoreDto(
      id: 'live-belleza',
      storeName: 'Brilla Bolivia',
      city: 'Cochabamba',
    ),
    LiveStoreDto(id: 'seller_1', storeName: 'TechZone Bolivia', city: 'La Paz'),
    LiveStoreDto(
      id: 'seller_4',
      storeName: 'Tejidos Illimani',
      city: 'El Alto',
    ),
  ];

  static const _datos = [
    (
      0,
      'Looks para el finde desde Bs 59',
      'LIVE',
      1782,
      _moda,
      ['Blusa de lino', 'Pantalón sastre', 'Vestido midi', 'Chaleco tejido'],
    ),
    (
      1,
      'Probamos la nueva colección de JAST',
      'LIVE',
      1264,
      _moda,
      [
        'Top acanalado',
        'Falda de mezclilla',
        'Vestido camisero',
        'Camisa oversize',
      ],
    ),
    (
      2,
      'Maquillaje para todos los días',
      'LIVE',
      843,
      _belleza,
      ['Rubor compacto', 'Labial mate', 'Protector solar', 'Paleta neutra'],
    ),
    (
      3,
      'Accesorios para tu celu en oferta',
      'ENDED',
      0,
      _tecnologia,
      [
        'Funda transparente',
        'Cargador USB-C',
        'Audífonos Bluetooth',
        'Soporte para celular',
      ],
    ),
    (
      4,
      'Abrigos tejidos en El Alto',
      'LIVE',
      337,
      _moda,
      ['Bufanda andina', 'Chaleco de lana', 'Gorro tejido', 'Cárdigan'],
    ),
    (
      0,
      'Adelanto de la colección de verano',
      'ENDED',
      0,
      _moda,
      ['Solera floral', 'Short de lino', 'Sombrero de tela'],
    ),
    (
      3,
      'Regalos tecnológicos para fin de año',
      'ENDED',
      0,
      _tecnologia,
      ['Cable trenzado', 'Luz para escritorio', 'Parlante portátil'],
    ),
    (
      2,
      'Rutina de cuidado para piel seca',
      'ENDED',
      0,
      _belleza,
      ['Limpiador suave', 'Crema hidratante', 'Sérum facial'],
    ),
    (
      1,
      'Así armamos tres looks para la oficina',
      'ENDED',
      0,
      _moda,
      ['Camisa blanca', 'Falda recta', 'Pantalón de vestir'],
    ),
  ];

  static final lives = List<LiveDetailDto>.unmodifiable(
    List.generate(_datos.length, (i) {
      final (tienda, titulo, estado, vistas, foto, nombres) = _datos[i];
      final id = 'live-demo-${i + 1}';
      final fecha = DateTime.utc(2026, 11, 20, 23);
      final tallas = foto == _moda ? const ['S', 'M', 'L'] : const ['Única'];
      final productos = List<LiveProductDto>.unmodifiable(
        List.generate(
          nombres.length,
          (j) => LiveProductDto(
            productId: '$id-prod-${j + 1}',
            title: nombres[j],
            imageUrl: _imagen(foto),
            price: 89 + j * 10,
            livePrice: 59 + j * 10,
            currentPrice: estado == 'LIVE' ? 59 + j * 10 : 89 + j * 10,
            stockAvailable: 8 + (i + j) * 2,
            purchasable: true,
            sizes: tallas,
            pinned: estado == 'LIVE' && j == 0,
            sortOrder: j,
          ),
        ),
      );
      return LiveDetailDto(
        id: id,
        title: titulo,
        coverUrl: _imagen(foto),
        tags: List.unmodifiable([
          foto == _moda
              ? 'moda'
              : foto == _belleza
              ? 'belleza'
              : 'tecnología',
        ]),
        status: estado,
        startedAt: estado == 'LIVE'
            ? fecha.subtract(Duration(minutes: 12 + i * 4))
            : null,
        endedAt: estado == 'ENDED'
            ? fecha.subtract(Duration(days: i - 6))
            : null,
        viewerCount: vistas,
        likesCount: vistas * 3,
        productsCount: productos.length,
        replayUrl: estado == 'ENDED' ? _replay : null,
        store: _tiendas[tienda],
        isOwner: false,
        peakViewers: vistas + 92,
        totalViewers: vistas * 2,
        commentsCount: vistas ~/ 12,
        products: productos,
        endedReason: estado == 'ENDED' ? 'MANUAL' : null,
      );
    }),
  );

  static const gifts = GiftsCatalogDto(
    coinValueBs: 0.1,
    data: [
      GiftTypeDto(id: 'rosa', name: 'Rosa', imageUrl: '', coins: 10),
      GiftTypeDto(id: 'brillo', name: 'Brillo', imageUrl: '', coins: 30),
      GiftTypeDto(id: 'corazon', name: 'Corazón', imageUrl: '', coins: 50),
      GiftTypeDto(id: 'estrella', name: 'Estrella', imageUrl: '', coins: 100),
      GiftTypeDto(
        id: 'doble-corazon',
        name: 'Doble corazón',
        imageUrl: '',
        coins: 200,
      ),
      GiftTypeDto(id: 'chispa', name: 'Chispa', imageUrl: '', coins: 500),
    ],
  );

  static final packages = List<CoinPackageDto>.unmodifiable([
    for (final (i, coins) in [100, 500, 1200, 3000].indexed)
      CoinPackageDto(
        id: 'monedas-$coins',
        name: '$coins monedas',
        coins: coins,
        bonusCoins: 0,
        totalCoins: coins,
        price: coins / 10,
        isActive: true,
        sortOrder: i,
      ),
  ]);

  static const wallet = CoinWalletDto(balance: 1250, pendingPurchases: []);

  static final adminLives = List<LiveDetailDto>.unmodifiable(
    lives.map(
      (live) => live.status == 'ENDED'
          ? LiveDetailDto.fromJson({
              ...live.toJson(),
              'startedAt': live.endedAt!
                  .subtract(const Duration(minutes: 46))
                  .toIso8601String(),
            })
          : live,
    ),
  );

  static const adminDemoUserId = '892e4871-137a-4cdb-9ab0-56d45d166b9b';
  static const adminGiftImage = 'demo://regalos/imagen';

  static final adminGifts = [
    for (final (i, gift) in gifts.data.indexed)
      GiftTypeDto(
        id: gift.id,
        name: gift.name,
        imageUrl: adminGiftImage,
        coins: gift.coins,
        platformPercentage: i == 1 ? 27.5 : 30,
        isActive: i != 5,
        sortOrder: i,
      ),
  ];

  static final adminPayouts = [
    for (final (i, status, amount) in [
      (0, 'PENDING', 82.65),
      (1, 'PROCESSING', 63.35),
      (2, 'FAILED', 71.50),
      (3, 'PAID', 106.25),
    ])
      GiftPayoutDto(
        id: 'pago-demo-${i + 1}',
        store: GiftPayoutStoreDto(
          id: _tiendas[i].id,
          storeName: _tiendas[i].storeName,
        ),
        amount: amount,
        status: status,
        createdAt: DateTime.utc(2026, 11, 19 - i, 20),
        periodStart: DateTime(2026, 11, 10),
        periodEnd: DateTime(2026, 11, 16),
        paidAt: status == 'PAID' ? DateTime.utc(2026, 11, 17, 18) : null,
        attempt: status == 'PENDING' ? 0 : 1,
        failureReason: status == 'FAILED'
            ? 'La cuenta bancaria fue rechazada.'
            : null,
      ),
  ];

  static final history = CoinHistoryDto(
    data: List.unmodifiable([
      CoinHistoryItemDto(
        id: 'mov-demo-2',
        type: 'GIFT_SENT',
        coins: -50,
        balanceAfter: 1250,
        createdAt: DateTime.utc(2026, 11, 19, 22),
        gift: CoinHistoryGiftDto(
          liveId: lives.first.id,
          liveTitle: lives.first.title,
          name: 'Corazón',
          imageUrl: '',
          quantity: 1,
        ),
      ),
      CoinHistoryItemDto(
        id: 'mov-demo-1',
        type: 'PURCHASE',
        coins: 1200,
        balanceAfter: 1300,
        createdAt: DateTime.utc(2026, 11, 19, 20),
      ),
    ]),
    meta: const LivePageMetaDto(total: 2, page: 1, limit: 20, totalPages: 1),
  );

  static const earnings = LiveEarningsDto(
    pending: PendingLiveEarningsDto(amount: 84, coins: 1200, gifts: 18),
    processing: 32,
    failed: 0,
    paid: 235,
    holdHours: 24,
    minimumBs: 1000,
    available: 1286.50,
    canWithdraw: true,
    missingBs: 0,
    byLive: [
      LiveEarningsBreakdownDto(
        liveId: 'live-demo-illimani',
        title: 'Novedades desde La Paz',
        grossBs: 2573,
        platformBs: 1286.50,
        netBs: 1286.50,
      ),
    ],
    payouts: [],
  );

  static const withdrawal = GiftPayoutDto(
    id: 'retiro-demo-regalos',
    amount: 1286.50,
    status: 'PENDING',
  );

  static const summary = GiftSummaryDto(
    gifts: 18,
    coins: 1200,
    sellerAmount: 84,
    topSenders: [
      GiftSummarySenderDto(
        userId: 'demo-mica',
        displayName: 'Micaela V.',
        coins: 500,
      ),
      GiftSummarySenderDto(
        userId: 'demo-dani',
        displayName: 'Daniela M.',
        coins: 200,
      ),
    ],
  );
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:jota_store/core/auth/auth_provider.dart';
import 'package:jota_store/core/auth/auth_state.dart';
import 'package:jota_store/core/config/app_features.dart';
import 'package:jota_store/core/error/app_exception.dart';
import 'package:jota_store/features/cart_checkout/data/checkout_quote_repository.dart';
import 'package:jota_store/features/chat/conversation_screen.dart';
import 'package:jota_store/core/mock/fixtures/sale_offer_fixtures.dart';
import 'package:jota_store/core/mock/mock_seeds.dart';
import 'package:jota_store/core/network/dto/app_config.dart';
import 'package:jota_store/core/network/dto/sale_offer.dart';
import 'package:jota_store/core/providers/chat_provider.dart';
import 'package:jota_store/core/providers/orders_provider.dart';
import 'package:jota_store/core/storage/storage_provider.dart';
import 'package:jota_store/core/utils/formatters.dart';
import 'package:jota_store/features/cart_checkout/presentation/screens/checkout_screen.dart';
import 'package:jota_store/features/cart_checkout/presentation/screens/payment_screen.dart';
import 'package:jota_store/features/cart_checkout/presentation/widgets/qr_countdown.dart';
import 'package:jota_store/features/catalog/presentation/models/catalog_models.dart';
import 'package:jota_store/features/catalog/presentation/screens/home_catalog_screen.dart';
import 'package:jota_store/features/catalog/presentation/screens/product_detail_screen.dart';
import 'package:jota_store/features/catalog/presentation/screens/product_form_screen.dart';
import 'package:jota_store/features/chat/sale_offer_widgets.dart';
import 'package:jota_store/features/lives/presentation/widgets/live_product_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Buyer extends AuthNotifier {
  _Buyer(super.ref);

  @override
  Future<void> checkAuthStatus() async {
    state = AuthAuthenticated(roles: ['BUYER']);
  }
}

void main() {
  final products = MockSeeds.products();
  final garment = products.firstWhere((product) => product.id == 'p6');

  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> pumpRouter(WidgetTester tester, GoRouter router, {bool legacyError = false}) async {
    addTearDown(router.dispose);
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(ProviderScope(
      overrides: [
        authProvider.overrideWith(_Buyer.new),
        sharedPreferencesProvider.overrideWithValue(prefs),
        if (legacyError)
          checkoutQuoteProvider.overrideWith((ref, request) async => throw ValidationException(
            'Las compras del marketplace se coordinan por chat con la tienda',
            errorDetails: {'code': 'MARKETPLACE_CHAT_ONLY'},
          )),
      ],
      child: MaterialApp.router(routerConfig: router),
    ));
    await tester.pumpAndSettle();
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  }

  void useTallViewport(WidgetTester tester) {
    tester.view.physicalSize = const Size(800, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  testWidgets('Seguir y Ver tienda comparten fila con texto grande', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
          child: SizedBox(
            width: 328, // 360 dp menos los márgenes de la sección.
            child: ProductStoreRow(
              seller: SellerData(
                sellerId: 's1',
                storeName: 'Tienda con un nombre muy largo de La Paz',
                storeIconUrl: '',
                rating: 5,
                reviewsCount: 10,
                isOfficial: true,
              ),
              onOpenStore: () {},
              followButton: OutlinedButton(onPressed: () {}, child: const Text('Seguir · 113')),
            ),
          ),
        ),
      ),
    ));
    final open = find.text('Ver tienda');
    final follow = find.text('Seguir · 113');
    expect(tester.getCenter(follow).dy, closeTo(tester.getCenter(open).dy, 1));
    expect(tester.getTopRight(follow).dx, lessThan(tester.getTopLeft(open).dx));
    expect(tester.takeException(), isNull);
    await close(tester);
  });

  testWidgets('Comprar sin WhatsApp abre la conversación del producto', (tester) async {
    useTallViewport(tester);
    final router = GoRouter(
      initialLocation: '/product/p6',
      routes: [
        GoRoute(path: '/product/p6', builder: (_, _) => const ProductDetailScreen(productId: 'p6')),
        GoRoute(path: '/chat/conversation/:id', builder: (_, _) => const Scaffold(body: Text('Conversación del producto'))),
      ],
    );
    await pumpRouter(tester, router);
    await tester.tap(find.text('Comprar'));
    await tester.pumpAndSettle();
    expect(find.text('¿Cómo quieres coordinar?'), findsNothing);
    expect(find.text('Conversación del producto'), findsOneWidget);
    await close(tester);
  });

  testWidgets('El marketplace carece de accesos al carrito', (tester) async {
    SharedPreferences.setMockInitialValues({
      'home_source': 'MANUAL',
      'home_department': 'LA_PAZ',
      'home_city': 'La Paz',
    });
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final router = GoRouter(routes: [
      GoRoute(path: '/', builder: (_, _) => const HomeCatalogScreen()),
    ]);
    await pumpRouter(tester, router);
    expect(find.byType(HomeCatalogScreen), findsOneWidget);
    expect(find.byTooltip('Carrito'), findsNothing);
    expect(find.byIcon(Icons.shopping_cart_outlined), findsNothing);
    expect(find.text('Al carrito'), findsNothing);
    await close(tester);
  });

  testWidgets('El checkout del live muestra un solo total y abre el QR', (tester) async {
    useTallViewport(tester);
    final live = MockSeeds.lives.first;
    final item = live.products.firstWhere((item) => item.purchasable && item.stockAvailable > 0);
    final product = products.where((p) => p.id == item.productId).firstOrNull;
    final request = livePurchase(live, item, product, size: (product?.sizes ?? item.sizes).firstOrNull);
    PaymentArgs? args;
    final router = GoRouter(routes: [
      GoRoute(path: '/', builder: (_, _) => CheckoutScreen(buyNow: request)),
      GoRoute(path: '/checkout/payment', builder: (_, state) {
        args = state.extra as PaymentArgs;
        return PaymentScreen(args: args);
      }),
    ]);
    await pumpRouter(tester, router);
    expect(find.text('Total a pagar'), findsOneWidget);
    await tester.tap(find.text('Generar QR de pago').hitTestable());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump();
    // El indicador de espera del banco sigue animándose durante el pago.
    await tester.pump(const Duration(milliseconds: 400));
    expect(args?.liveId, live.id);
    expect(find.text('Pagar con QR'), findsOneWidget);
    expect(find.byType(QrCountdown), findsOneWidget);
    await close(tester);
  });

  testWidgets('El 400 de compra directa ofrece abrir el chat', (tester) async {
    final router = GoRouter(routes: [
      GoRoute(path: '/', builder: (_, _) => CheckoutScreen(buyNow: BuyNowRequest(product: garment))),
      GoRoute(path: '/chat/conversation/:id', builder: (_, _) => const Scaffold(body: Text('Chat alternativo'))),
    ]);
    await pumpRouter(tester, router, legacyError: true);
    expect(find.text('Las compras del marketplace se coordinan por chat con la tienda'), findsOneWidget);
    await tester.tap(find.text('Abrir chat'));
    await tester.pumpAndSettle();
    expect(find.text('Chat alternativo'), findsOneWidget);
    await close(tester);
  });

  testWidgets('La tarjeta pendiente del chat abre el pago vinculado a la conversación', (tester) async {
    if (!AppFeatures.paymentsEnabled) return; // Solo aplica con PAYMENTS_ENABLED=true
    useTallViewport(tester);
    PaymentArgs? args;
    final router = GoRouter(routes: [
      GoRoute(path: '/', builder: (_, _) => const ConversationScreen(chatId: 'chat_3', shopName: 'Tejidos Illimani')),
      GoRoute(path: '/checkout/payment', builder: (_, state) {
        args = state.extra as PaymentArgs;
        return PaymentScreen(args: args);
      }),
    ]);
    await pumpRouter(tester, router);
    final pay = find.text('Pagar').hitTestable();
    await tester.scrollUntilVisible(
      pay,
      250,
      scrollable: find.descendant(
        of: find.byType(ListView),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.pump();
    await tester.tap(pay);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(args?.chatId, 'chat_3');
    expect(find.text('Pagar con QR'), findsOneWidget);
    expect(find.byType(QrCountdown), findsOneWidget);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(PaymentScreen)),
    );
    final payment = container.read(paymentIntentDetailProvider(args!.intentId))!;
    final chat = container.read(chatSessionsProvider).singleWhere(
      (chat) => chat.id == 'chat_3',
    );
    expect(chat.orderId, payment.orders.single.id);
    await close(tester);
  });

  testWidgets('La tarjeta del vendedor calcula cantidad, variante y tarifa', (tester) async {
    final product = garment.copyWith(price: 250, stockAvailable: 2, productVariants: const [
      ProductVariant(id: 'm', size: 'Talla M', price: 255, stockAvailable: 2),
    ]);
    final config = AppConfigDto.fromJson({'serviceFeeTiers': [
      {'upTo': 300, 'fee': 2}, {'upTo': null, 'fee': 5},
    ]});
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: SaleOfferSheet(product: product, config: config))));
    await tester.tap(find.text('Variante'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Talla M').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Sumar unidad'));
    await tester.pump();
    expect(find.text('Tarifa por uso de la app'), findsOneWidget);
    expect(find.text(formatBs(515)), findsOneWidget);
    final addButton = find.byWidgetPredicate(
      (widget) => widget is IconButton && widget.tooltip == 'Sumar unidad',
    );
    expect(tester.widget<IconButton>(addButton).onPressed, isNull);
  });

  testWidgets('La burbuja muestra los estados y habilita el pago pendiente', (tester) async {
    var tapped = false;
    const labels = ['Pendiente de pago', 'Pago en curso', 'Pagada', 'Cancelada', 'Vencida'];
    for (final (index, json) in saleOfferFixtures.indexed) {
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: SaleOfferBubble(
        offer: SaleOfferDto.fromJson(json), onPay: () => tapped = true,
      ))));
      expect(find.text('Tarjeta de venta · ${labels[index]}'), findsOneWidget);
      expect(find.text('Pagar'), index == 0 ? findsOneWidget : findsNothing);
      if (index == 0) {
        await tester.tap(find.text('Pagar'));
        expect(tapped, isTrue);
      }
    }
  });

  testWidgets('La tarjeta sin tallas se puede enviar sin selector', (tester) async {
    final product = garment.copyWith(
      clearMeasurements: true,
      variants: const [],
      productVariants: const [],
      hasSizes: false,
      stockAvailable: 2,
    );
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: SaleOfferSheet(
      product: product, config: AppConfigDto.defaults,
    ))));

    expect(find.text('Elige la talla'), findsNothing);
    expect(find.byType(ChoiceChip), findsNothing);
    expect(tester.widget<ElevatedButton>(find.widgetWithText(ElevatedButton, 'Enviar tarjeta')).onPressed, isNotNull);
  });

  testWidgets('La tarjeta exige una talla y devuelve la seleccionada', (tester) async {
    final product = garment.copyWith(
      measurements: const ProductMeasurements(sizes: {'30': {'cintura': 70}, '32': {'cintura': 74}}),
      productVariants: const [],
      stockAvailable: 2,
    );
    String? size;
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: Builder(
      builder: (context) => TextButton(
        onPressed: () async {
          size = (await showSaleOfferSheet(context, product, AppConfigDto.defaults))?.size;
        },
        child: const Text('Abrir tarjeta'),
      ),
    ))));
    await tester.tap(find.text('Abrir tarjeta'));
    await tester.pumpAndSettle();

    final send = find.widgetWithText(ElevatedButton, 'Enviar tarjeta');
    expect(find.text('Elige la talla'), findsOneWidget);
    expect(tester.widget<ElevatedButton>(send).onPressed, isNull);
    await tester.tap(find.widgetWithText(ChoiceChip, '32'));
    await tester.pumpAndSettle();
    expect(tester.widget<ElevatedButton>(send).onPressed, isNotNull);
    await tester.ensureVisible(send);
    await tester.tap(send);
    await tester.pumpAndSettle();
    expect(size, '32');
  });

  testWidgets('El formulario muestra y previsualiza el mensaje automático', (tester) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [authProvider.overrideWith(_Buyer.new)],
      child: MaterialApp(home: ProductFormScreen(productToEdit: garment)),
    ));
    final field = find.byWidgetPredicate(
      (widget) => widget is TextField && widget.maxLength == 500,
    );
    await tester.scrollUntilVisible(
      field,
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Mensaje automático para el comprador'), findsOneWidget);
    expect(garment.chatGreeting, isNotNull);
    expect(field, findsOneWidget);
    expect(tester.widget<TextField>(field).controller?.text, garment.chatGreeting);
    const greeting = '¡Hola! Coordinemos la entrega.';
    await tester.enterText(field, greeting);
    await tester.pump();
    final preview = find.widgetWithText(ListTile, 'Vista previa');
    expect(preview, findsOneWidget);
    expect(
      find.descendant(of: preview, matching: find.text(greeting)),
      findsOneWidget,
    );
    await close(tester);
  });

  testWidgets('La descripción es obligatoria y se valida antes de guardar', (tester) async {
    final product = products.firstWhere((product) => product.id == 'p1');
    await tester.pumpWidget(ProviderScope(
      overrides: [
        authProvider.overrideWith(_Buyer.new),
        appConfigProvider.overrideWith((ref) async => AppConfigDto.defaults),
      ],
      child: MaterialApp(home: ProductFormScreen(
        productToEdit: product.copyWith(description: '  '),
      )),
    ));

    await tester.tap(find.widgetWithText(ElevatedButton, 'Guardar cambios'));
    await tester.pumpAndSettle();

    expect(find.text('Descripción (obligatoria)'), findsOneWidget);
    expect(find.text('Ingresa una descripción').hitTestable(), findsOneWidget);
    expect(find.text('Revisa los campos marcados en rojo'), findsOneWidget);
    await close(tester);
  });

  testWidgets('Con medidas obligatorias, una prenda sin tallas muestra el error antes de guardar', (tester) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        authProvider.overrideWith(_Buyer.new),
        appConfigProvider.overrideWith((ref) async => AppConfigDto.defaults),
        AppFeatures.productMeasurementsRequired.overrideWithValue(true),
      ],
      child: MaterialApp(home: ProductFormScreen(
        productToEdit: garment.copyWith(clearMeasurements: true),
      )),
    ));

    await tester.tap(find.widgetWithText(ElevatedButton, 'Guardar cambios'));
    await tester.pumpAndSettle();

    expect(find.text('Medidas por talla (obligatorio)').hitTestable(), findsOneWidget);
    expect(find.text('Agrega al menos una talla e indica sus medidas').hitTestable(), findsOneWidget);
    expect(find.text('Revisa los campos marcados en rojo'), findsOneWidget);
    await close(tester);
  });

  testWidgets('Guardar lleva al primer campo inválido fuera de pantalla', (tester) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        authProvider.overrideWith(_Buyer.new),
        appConfigProvider.overrideWith((ref) async => AppConfigDto.defaults),
      ],
      child: MaterialApp(home: ProductFormScreen(productToEdit: garment)),
    ));
    final title = find.byWidgetPredicate((widget) => widget is TextField && widget.maxLength == 80);
    await tester.ensureVisible(title);
    await tester.enterText(title, '');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();

    final scrollable = find.byType(Scrollable).first;
    final scroll = tester.state<ScrollableState>(scrollable).position;
    scroll.jumpTo(scroll.maxScrollExtent);
    await tester.pumpAndSettle();
    expect(title.hitTestable(), findsNothing);

    final save = find.widgetWithText(ElevatedButton, 'Guardar cambios');
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(title.hitTestable(), findsOneWidget);
    expect(tester.getRect(title).bottom, lessThan(tester.getTopLeft(save).dy));
    expect(find.text('Escribe un título de al menos 5 caracteres'), findsOneWidget);
    await close(tester);
  });
}

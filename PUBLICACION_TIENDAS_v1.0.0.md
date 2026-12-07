# Publicación de Jast 1.0.0+4

| Bandera | Valor predeterminado | Función |
| --- | --- | --- |
| `PAYMENTS_ENABLED` | `false` | Checkout, QR, cobros, planes, destacados pagados y compras de monedas |
| `DELIVERY_ENABLED` | `false` | Envíos, zonas, seguimiento, repartidores y operadores de depósito |
| `LIVES_ENABLED` | `true` | Transmisiones públicas y gestión de lives de la tienda |

En esta versión el comprador y el vendedor acuerdan el pago y la entrega por chat. La tienda puede publicar el aviso «Venta coordinada» en la conversación. Ambas partes pueden compartir un punto en el mapa. El carrito del marketplace conserva su redirección a Inicio.

## Compilación de producción

```sh
flutter build appbundle --release --dart-define=USE_MOCK=false --dart-define=ALLOW_DEMO=false --dart-define=API_URL=https://api.buyjastsell.app --dart-define=PAYMENTS_ENABLED=false --dart-define=DELIVERY_ENABLED=false --dart-define=LIVES_ENABLED=true
```

Para generar el APK de prueba, sustituye `appbundle` por `apk`. Sin `android/key.properties` la compilación Android usa firma debug. Configura la clave de carga antes de generar el AAB de publicación.

En macOS con Xcode y la firma de distribución configurada, sustituye `appbundle` por `ipa` con los mismos argumentos. Revisa el informe de privacidad del archivo de Xcode, incluidos los SDK, antes de enviarlo.

## Reactivación

En una nueva compilación, cambia `PAYMENTS_ENABLED` o `DELIVERY_ENABLED` a `true` según corresponda. Habilita también los servicios correspondientes en el backend. Si se vuelve a ofrecer rastreo de repartidores en segundo plano, restaura los permisos y la configuración nativa de ubicación antes de publicar esa función.

La eliminación de cuenta está en **Mi perfil → Privacidad → Eliminar mi cuenta**.

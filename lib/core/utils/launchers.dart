import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

Future<void> openSupportWhatsapp(BuildContext context, Uri uri) =>
    openWhatsapp(context, uri);

Future<void> openWhatsapp(BuildContext context, Uri uri) async {
  try {
    if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
  } on Exception {
    // El dispositivo puede no tener una aplicación para abrir el enlace.
  }
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(content: Text('No pudimos abrir WhatsApp. Inténtalo de nuevo.')),
  );
}

/// Abre Google Maps (o el navegador) con la ruta hasta el punto.
Future<void> openDirections(BuildContext context, double lat, double lng) async {
  final uri = Uri.parse('https://www.google.com/maps/dir/?api=1&destination=$lat,$lng&travelmode=driving');
  final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
  if (!ok && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No se pudo abrir el mapa')));
  }
}

/// Abre el marcador del teléfono con el número (no llama solo).
Future<void> callPhone(BuildContext context, String phone) async {
  final digits = phone.replaceAll(RegExp(r'[^0-9+]'), '');
  if (digits.isEmpty) return;
  final ok = await launchUrl(Uri(scheme: 'tel', path: digits));
  if (!ok && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No se pudo abrir el marcador')));
  }
}

/// «Cómo llegar» + «Llamar» para el repartidor (parada, tienda o comprador).
class ContactActions extends StatelessWidget {
  const ContactActions({super.key, this.lat, this.lng, this.phone});

  final double? lat;
  final double? lng;
  final String? phone;

  @override
  Widget build(BuildContext context) {
    final hasPin = lat != null && lng != null;
    final hasPhone = phone != null && phone!.replaceAll(RegExp(r'[^0-9]'), '').length >= 7;
    if (!hasPin && !hasPhone) return const SizedBox.shrink();
    return Wrap(
      spacing: 4,
      children: [
        if (hasPin)
          TextButton.icon(
            onPressed: () => openDirections(context, lat!, lng!),
            icon: const Icon(Icons.directions_outlined, size: 18),
            label: const Text('Cómo llegar'),
          ),
        if (hasPhone)
          TextButton.icon(
            onPressed: () => callPhone(context, phone!),
            icon: const Icon(Icons.call_outlined, size: 18),
            label: const Text('Llamar'),
          ),
      ],
    );
  }
}

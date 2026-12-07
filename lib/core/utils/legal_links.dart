import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

enum LegalLink {
  terms('Términos y Condiciones', 'terminos'),
  privacy('Política de Privacidad', 'privacidad'),
  community('Normas de la comunidad', 'normas');

  const LegalLink(this.label, this.path);
  final String label;
  final String path;

  Future<void> open(BuildContext context) async {
    try {
      if (await launchUrl(
        Uri.https('buyjastsell.app', '/$path'),
        mode: LaunchMode.externalApplication,
      )) {
        return;
      }
    } catch (_) {
      // El dispositivo puede no tener un navegador disponible.
    }
    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('No se pudo abrir $label.')));
  }
}

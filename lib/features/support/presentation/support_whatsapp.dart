import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/config/app_features.dart';

final supportWhatsappUriProvider = Provider<Uri?>((ref) {
  final raw = ref.watch(appConfigProvider).value?.supportWhatsapp;
  final number = raw?.replaceAll(RegExp(r'[+\s]'), '');
  if (number == null || !RegExp(r'^\d+$').hasMatch(number)) return null;
  return Uri.https('wa.me', '/$number');
});

const supportWhatsappLabel = 'Escribir por WhatsApp';

Future<void> openSupportWhatsapp(BuildContext context, Uri uri) async {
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

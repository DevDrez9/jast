import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_features.dart';

export '../../../core/utils/launchers.dart' show openSupportWhatsapp;

final supportWhatsappUriProvider = Provider<Uri?>((ref) {
  final raw = ref.watch(appConfigProvider).value?.supportWhatsapp;
  final number = raw?.replaceAll(RegExp(r'[+\s]'), '');
  if (number == null || !RegExp(r'^\d+$').hasMatch(number)) return null;
  return Uri.https('wa.me', '/$number');
});

const supportWhatsappLabel = 'Escribir por WhatsApp';

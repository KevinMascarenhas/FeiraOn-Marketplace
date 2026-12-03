import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'ui_kit.dart';

/// Abre o endereço no app de mapas.
Future<void> openMap(BuildContext context, String address) async {
  if (address.trim().isEmpty) {
    showAppSnack(context, 'Endereço não informado.');
    return;
  }
  final uri = Uri.https('www.google.com', '/maps/search/', {
    'api': '1',
    'query': address,
  });
  await _open(context, uri);
}

Future<void> _open(BuildContext context, Uri uri) async {
  final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
  if (!ok && context.mounted) {
    showAppSnack(context, 'Não foi possível abrir o link.');
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../data/providers.dart';

import 'ui_kit.dart';

/// Só os dígitos do telefone, com o 55 do Brasil na frente.
String? whatsappNumber(String? phone) {
  final digits = phone?.replaceAll(RegExp(r'\D'), '') ?? '';
  if (digits.length < 10) return null;
  return digits.startsWith('55') && digits.length > 11 ? digits : '55$digits';
}

/// Abre a conversa no WhatsApp com [phone] (e uma mensagem pronta).
Future<void> openWhatsApp(
  BuildContext context,
  String? phone, {
  String message = '',
  String missing = 'Esta loja ainda não cadastrou um WhatsApp.',
}) async {
  final number = whatsappNumber(phone);
  if (number == null) {
    showAppSnack(context, missing);
    return;
  }
  final uri = Uri.https('wa.me', '/$number', {
    if (message.isNotEmpty) 'text': message,
  });
  await _open(context, uri);
}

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

/// WhatsApp do suporte do FeiraOn (`app_config/home.supportWhatsapp`).
Future<void> openSupport(BuildContext context, WidgetRef ref) => openWhatsApp(
  context,
  ref.read(homeConfigProvider).value?.supportWhatsapp,
  message: 'Olá! Preciso de ajuda com o FeiraOn.',
  missing: 'O suporte ainda não tem um WhatsApp cadastrado.',
);

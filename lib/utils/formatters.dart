import 'package:intl/intl.dart';

final NumberFormat _brl = NumberFormat.currency(locale: 'pt_BR', symbol: r'R$');
final DateFormat _dateTime = DateFormat('dd/MM/yyyy HH:mm', 'pt_BR');
final DateFormat _date = DateFormat('dd/MM/yyyy', 'pt_BR');

/// Preços são guardados em centavos (int) para evitar erro de ponto flutuante.
/// Ex.: 1250 -> "R$ 12,50".
String formatPrice(int cents) => _brl.format(cents / 100);

String formatDateTime(DateTime date) => _dateTime.format(date);

String formatDate(DateTime date) => _date.format(date);

/// Converte o texto digitado em centavos: "12,50", "12.50", "R$ 1.234,5"
/// e "12" são aceitos. Devolve `null` se não for um valor válido.
int? parseCents(String input) {
  final text = input.replaceAll(RegExp(r'[^0-9,.]'), '');
  if (text.isEmpty) return null;
  final comma = text.lastIndexOf(',');
  final dot = text.lastIndexOf('.');
  final decimalAt = comma > dot ? comma : dot;
  String whole;
  String fraction;
  // Separador decimal = último separador seguido de 1 ou 2 dígitos.
  if (decimalAt >= 0 && text.length - decimalAt - 1 <= 2) {
    whole = text.substring(0, decimalAt).replaceAll(RegExp(r'[,.]'), '');
    fraction = text.substring(decimalAt + 1).padRight(2, '0');
  } else {
    whole = text.replaceAll(RegExp(r'[,.]'), '');
    fraction = '00';
  }
  if (whole.isEmpty) whole = '0';
  final value = int.tryParse(whole);
  final cents = int.tryParse(fraction);
  if (value == null || cents == null) return null;
  return value * 100 + cents;
}

/// Centavos no formato do campo de texto: 1250 -> "12,50".
String centsToInput(int cents) =>
    '${cents ~/ 100},${(cents % 100).toString().padLeft(2, '0')}';

/// Data relativa curta: "Hoje", "Ontem", "Há 3 dias", "Há 2 semanas",
/// "Há 5 meses" ou "12/03/2025" (mais de um ano). `null` = "Agora há pouco"
/// (o horário do servidor ainda não chegou).
String formatRelativeDate(DateTime? date, {DateTime? now}) {
  if (date == null) return 'Agora há pouco';
  final today = now ?? DateTime.now();
  final days = DateTime(
    today.year,
    today.month,
    today.day,
  ).difference(DateTime(date.year, date.month, date.day)).inDays;
  if (days <= 0) return 'Hoje';
  if (days == 1) return 'Ontem';
  if (days < 7) return 'Há $days dias';
  if (days < 30) {
    final weeks = days ~/ 7;
    return weeks == 1 ? 'Há 1 semana' : 'Há $weeks semanas';
  }
  if (days < 365) {
    final months = days ~/ 30;
    return months == 1 ? 'Há 1 mês' : 'Há $months meses';
  }
  return formatDate(date);
}

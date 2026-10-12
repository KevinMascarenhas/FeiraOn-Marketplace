import 'package:intl/intl.dart';

final NumberFormat _brl = NumberFormat.currency(locale: 'pt_BR', symbol: r'R$');
final DateFormat _dateTime = DateFormat('dd/MM/yyyy HH:mm', 'pt_BR');

/// Preços são guardados em centavos (int) para evitar erro de ponto flutuante.
/// Ex.: 1250 -> "R$ 12,50".
String formatPrice(int cents) => _brl.format(cents / 100);

String formatDateTime(DateTime date) => _dateTime.format(date);

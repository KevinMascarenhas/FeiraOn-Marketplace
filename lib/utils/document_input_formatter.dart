import 'package:flutter/services.dart';

import 'documents.dart';

/// Máscara de CPF/CNPJ no campo de texto: aceita números e letras (CNPJ
/// alfanumérico), converte para maiúsculas e coloca pontos, barra e traço
/// enquanto a pessoa digita. Com até 11 números a máscara é de CPF; a partir
/// do 12º caractere (ou de uma letra) vira CNPJ.
class DocumentInputFormatter extends TextInputFormatter {
  const DocumentInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final value = _skipSeparatorOnBackspace(oldValue, newValue);
    final masked = maskDocument(value.text);
    // Mantém o cursor depois do mesmo caractere "de verdade" que estava
    // antes dele (ignorando pontos, barra e traço).
    final cursor = value.selection.isValid
        ? value.selection.extentOffset.clamp(0, value.text.length).toInt()
        : value.text.length;
    final charsBefore = sanitizeDocumentInput(
      value.text.substring(0, cursor),
    ).length;
    var offset = 0;
    if (charsBefore > 0) {
      offset = masked.length;
      var seen = 0;
      for (var i = 0; i < masked.length; i++) {
        if (!'./-'.contains(masked[i])) seen++;
        if (seen == charsBefore) {
          offset = i + 1;
          break;
        }
      }
    }
    return TextEditingValue(
      text: masked,
      selection: TextSelection.collapsed(offset: offset),
    );
  }

  /// Apagar um ponto, a barra ou o traço não muda o documento (a máscara
  /// colocaria de volta e o cursor ficaria preso). Nesse caso apaga também
  /// o caractere antes dele.
  static TextEditingValue _skipSeparatorOnBackspace(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final removedOnlySeparator =
        newValue.text.length < oldValue.text.length &&
        sanitizeDocumentInput(newValue.text) ==
            sanitizeDocumentInput(oldValue.text);
    if (!removedOnlySeparator || !newValue.selection.isValid) return newValue;
    final cursor = newValue.selection.extentOffset;
    for (var i = cursor - 1; i >= 0; i--) {
      if ('./-'.contains(newValue.text[i])) continue;
      return TextEditingValue(
        text: newValue.text.substring(0, i) + newValue.text.substring(i + 1),
        selection: TextSelection.collapsed(offset: i),
      );
    }
    return newValue;
  }
}

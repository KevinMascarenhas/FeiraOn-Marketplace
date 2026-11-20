import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'ui_kit.dart';

/// Abre a galeria ou a câmera e devolve a foto já reduzida (JPEG), pronta
/// para o `MediaRepository`. `null` = o usuário desistiu.
///
/// [maxWidth] e a qualidade 70 deixam uma foto de produto com ~100 KB,
/// bem abaixo do limite de 1 MB de um documento do Firestore.
Future<Uint8List?> pickImageBytes(
  BuildContext context, {
  double maxWidth = 1000,
}) async {
  final source = await showModalBottomSheet<ImageSource>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: const Text('Escolher da galeria'),
            onTap: () => Navigator.pop(sheetContext, ImageSource.gallery),
          ),
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined),
            title: const Text('Tirar foto'),
            onTap: () => Navigator.pop(sheetContext, ImageSource.camera),
          ),
        ],
      ),
    ),
  );
  if (source == null) return null;
  try {
    final file = await ImagePicker().pickImage(
      source: source,
      maxWidth: maxWidth,
      maxHeight: maxWidth,
      imageQuality: 70,
    );
    if (file == null) return null;
    return await file.readAsBytes();
  } catch (_) {
    if (context.mounted) {
      showAppSnack(context, 'Não foi possível abrir a foto.');
    }
    return null;
  }
}

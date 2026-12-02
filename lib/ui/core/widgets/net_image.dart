import 'dart:typed_data';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/providers.dart';
import '../../../data/repositories/media_repository.dart';
import '../theme/app_colors.dart';

/// Bytes de uma foto `media:<id>` guardada no Firestore. Fica em cache
/// enquanto o app estiver aberto (as fotos não mudam depois de enviadas).
final mediaBytesProvider = FutureProvider.family<Uint8List?, String>(
  (ref, url) => ref.watch(mediaRepositoryProvider).fetch(url),
);

/// Imagem com cache, cantos arredondados e placeholder.
///
/// Aceita links da internet (`https://...`) e fotos enviadas pelo app
/// (`media:<id>`, ver `MediaRepository`).
class NetImage extends ConsumerWidget {
  const NetImage({
    required this.url,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.radius = 0,
    this.icon = Icons.image_outlined,
    super.key,
  });

  final String? url;
  final double? width;
  final double? height;
  final BoxFit fit;
  final double radius;

  /// Ícone do placeholder (enquanto carrega ou se falhar).
  final IconData icon;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final placeholder = ColoredBox(
      color: AppColors.surfaceContainerLow,
      child: Center(
        child: Icon(icon, color: AppColors.outlineVariant, size: 28),
      ),
    );

    final link = url;
    final Widget image;
    if (link == null || link.isEmpty) {
      image = placeholder;
    } else if (MediaRepository.isMediaUrl(link)) {
      final bytes = ref.watch(mediaBytesProvider(link)).value;
      image = bytes == null
          ? placeholder
          : Image.memory(
              bytes,
              fit: fit,
              width: width,
              height: height,
              gaplessPlayback: true,
              errorBuilder: (_, _, _) => placeholder,
            );
    } else if (kIsWeb) {
      // No navegador, fotos de sites sem CORS (jornais, prefeitura...) não
      // carregam pelo canvas; o `fallback` mostra essas como <img> comum.
      image = Image.network(
        link,
        fit: fit,
        width: width,
        height: height,
        gaplessPlayback: true,
        webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
        loadingBuilder: (_, child, progress) =>
            progress == null ? child : placeholder,
        errorBuilder: (_, _, _) => placeholder,
      );
    } else {
      image = CachedNetworkImage(
        imageUrl: link,
        fit: fit,
        width: width,
        height: height,
        placeholder: (_, _) => placeholder,
        errorWidget: (_, _, _) => placeholder,
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(width: width, height: height, child: image),
    );
  }
}

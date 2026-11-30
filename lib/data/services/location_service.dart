import 'package:geolocator/geolocator.dart';

import '../../domain/models/coordinates.dart';
import '../../utils/app_exception.dart';

/// GPS do aparelho (ou do navegador, na web), via `geolocator`.
class LocationService {
  const LocationService();

  /// Posição atual.
  ///
  /// Com [ask] `true`, pede a permissão se preciso e lança [AppException]
  /// com a mensagem para o usuário quando não der. Com [ask] `false`, só lê
  /// se a permissão já foi dada (sem pop-up) e devolve `null` caso
  /// contrário.
  Future<Coordinates?> current({bool ask = true}) async {
    Never fail(String message) => throw AppException(message);

    if (!await Geolocator.isLocationServiceEnabled()) {
      if (!ask) return null;
      fail('Ative a localização do aparelho para continuar.');
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      if (!ask) return null;
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.unableToDetermine) {
      if (!ask) return null;
      fail('Permissão de localização negada.');
    }
    if (permission == LocationPermission.deniedForever) {
      if (!ask) return null;
      fail(
        'A localização está bloqueada para o FeiraOn. Libere nas '
        'configurações do aparelho ou do navegador.',
      );
    }
    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 20),
        ),
      );
      return Coordinates(position.latitude, position.longitude);
    } on Exception {
      if (!ask) return null;
      fail('Não foi possível obter sua localização. Tente de novo.');
    }
  }
}

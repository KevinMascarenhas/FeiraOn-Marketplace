// ARQUIVO PROVISÓRIO.
//
// Será substituído automaticamente ao rodar, na raiz do projeto:
//
//   dart pub global activate flutterfire_cli
//   flutterfire configure --project=<id-do-projeto-firebase>
//
// Até lá o app não inicia (o Firebase precisa das chaves do projeto).
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform => throw UnsupportedError(
        'Firebase ainda não configurado. Rode `flutterfire configure` '
        'na raiz do projeto (veja o README).',
      );
}

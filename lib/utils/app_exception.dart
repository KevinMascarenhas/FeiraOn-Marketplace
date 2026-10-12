/// Erro de domínio com mensagem pronta para exibir ao usuário (pt-BR).
///
/// Repositórios convertem exceções técnicas (Firebase, rede) em
/// [AppException]; ViewModels só precisam ler [message].
class AppException implements Exception {
  const AppException(this.message);

  final String message;

  @override
  String toString() => message;
}

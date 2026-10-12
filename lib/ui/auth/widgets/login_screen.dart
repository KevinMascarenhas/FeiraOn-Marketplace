import 'package:flutter/material.dart';

// TODO: implementar a tela + ViewModel em ../view_models/
class LoginScreen extends StatelessWidget {
  const LoginScreen({this.redirectTo, super.key});

  final String? redirectTo;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Entrar')),
        body: const Center(child: Text('Em construção')),
      );
}

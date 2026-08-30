// ==========================
// ARQUIVO: splash_screen.dart
// ==========================
//
// Tela de abertura (SplashScreen) do aplicativo. É a primeira tela
// exibida ao iniciar o app: mostra o nome/logo do "Organizador Escolar"
// por aproximadamente 2 segundos e, em seguida, redireciona
// automaticamente para a TelaPrincipal.
//
// Aproveita o momento de abertura para: incrementar o contador de
// acessos (SharedPreferences) e verificar se é a primeira execução
// do aplicativo, demonstrando o uso do PreferencesService logo no
// início do fluxo do app.

import 'dart:async';

import 'package:flutter/material.dart';

import '../telas/tela_principal.dart';
import '../services/preferences_service.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  final PreferencesService _preferencesService = PreferencesService();

  @override
  void initState() {
    super.initState();
    _iniciarAplicativo();
  }

  Future<void> _iniciarAplicativo() async {
    // Demonstra o uso do SharedPreferences já na inicialização do app.
    final acessos =
        await _preferencesService.incrementarContadorAcessos();
    final primeiraExecucao =
        await _preferencesService.verificarPrimeiraExecucao();

    debugPrint(
      'Acesso número $acessos. Primeira execução? $primeiraExecucao',
    );

    // Mantém a SplashScreen visível por ~2 segundos.
    await Future.delayed(const Duration(seconds: 2));

    if (!mounted) return;

    // Redireciona automaticamente para a tela principal do app,
    // substituindo a SplashScreen na pilha de navegação (para que o
    // usuário não consiga "voltar" para ela).
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const TelaPrincipal()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.indigo,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.menu_book,
              size: 100,
              color: Colors.white,
            ),
            const SizedBox(height: 20),
            const Text(
              'Rotina Escolar\nInteligente',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 26,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 40),
            const CircularProgressIndicator(
              color: Colors.white,
            ),
          ],
        ),
      ),
    );
  }
}

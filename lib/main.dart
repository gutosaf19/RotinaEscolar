// ==========================
// ARQUIVO: main.dart
// ==========================

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'pages/splash_screen.dart';

void main() {
  runApp(const OrganizadorEscolarApp());
}

class OrganizadorEscolarApp extends StatelessWidget {
  const OrganizadorEscolarApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Rotina Escolar Inteligente',

      // Idioma português do Brasil: faz o seletor de data e de horário
      // (usados no calendário e nos formulários) aparecerem em português.
      locale: const Locale('pt', 'BR'),
      supportedLocales: const [Locale('pt', 'BR')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],

      theme: ThemeData(
        primarySwatch: Colors.indigo,

        scaffoldBackgroundColor: Colors.grey.shade100,

        appBarTheme: const AppBarTheme(
          centerTitle: true,
          elevation: 4,
        ),
      ),

      // O app agora inicia pela SplashScreen, que exibe o nome do
      // aplicativo por ~2 segundos e redireciona automaticamente
      // para a TelaPrincipal (funcionalidade original preservada).
      home: const SplashScreen(),
    );
  }
}

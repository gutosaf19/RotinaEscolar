// ==========================
// ARQUIVO: tela_inicio.dart
// ==========================
// ARQUIVO: tela_inicio.dart
// ==========================

import 'package:flutter/material.dart';

import '../componentes/previa_proximos.dart';

class TelaInicio extends StatelessWidget {
  final int quantidadeTarefas;

  // Ação do botão "Calendário Escolar" e da prévia de próximos compromissos.
  final VoidCallback aoAbrirCalendario;

  const TelaInicio({
    super.key,
    required this.quantidadeTarefas,
    required this.aoAbrirCalendario,
  });

  @override
  Widget build(BuildContext context) {
    // ListView: a tela agora rola, pois além do cartão de boas-vindas
    // exibe a prévia dos próximos compromissos (SQLite + BrasilAPI).
    return ListView(
      padding: const EdgeInsets.only(bottom: 20),
      children: [
        Card(
        elevation: 8,
        margin: const EdgeInsets.all(20),

        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),

        child: Padding(
          padding: const EdgeInsets.all(25),

          child: Column(
            mainAxisSize: MainAxisSize.min,

            children: [

              Hero(
                tag: "iconeEscola",

                child: const Icon(
                  Icons.menu_book,
                  size: 90,
                  color: Colors.indigo,
                ),
              ),

              const SizedBox(height: 20),

              const Text(
                "Bem-vindo ao seu Organizador Escolar!",

                textAlign: TextAlign.center,

                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 15),

              Text(
                "Você possui $quantidadeTarefas tarefa(s) cadastrada(s).",

                style: const TextStyle(
                  fontSize: 18,
                ),
              ),

              // Acesso direto ao Calendário Escolar.
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: aoAbrirCalendario,
                icon: const Icon(Icons.calendar_today),
                label: const Text("Calendário Escolar"),
              ),
            ],
          ),
        ),
      ),

        // Prévia: próximos eventos, provas, trabalhos e feriados.
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: PreviaProximos(aoAbrirCalendario: aoAbrirCalendario),
        ),
      ],
    );
  }
}
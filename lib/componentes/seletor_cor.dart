// ==========================
// ARQUIVO: seletor_cor.dart
// ==========================
//
// Seletor de cor usado nos formulários (evento e data importante).
// Mostra a paleta do calendário (CoresCalendario.paleta) como bolinhas.
// O valor devolvido é o ÍNDICE da cor na paleta, que é o que fica salvo
// no SQLite. Para eventos, a opção "Padrão" (índice nulo) usa a cor da
// categoria.

import 'package:flutter/material.dart';

import '../models/item_calendario.dart';

class SeletorCor extends StatelessWidget {
  /// Índice selecionado (nulo = padrão da categoria).
  final int? selecionado;

  /// Chamado ao escolher uma cor (null quando escolhe "Padrão").
  final ValueChanged<int?> aoMudar;

  /// Mostra a opção "Padrão" (somente para eventos).
  final bool permitirPadrao;

  /// Cor mostrada na opção "Padrão" (a da categoria atual).
  final Color? corPadrao;

  const SeletorCor({
    super.key,
    required this.selecionado,
    required this.aoMudar,
    this.permitirPadrao = false,
    this.corPadrao,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        if (permitirPadrao)
          ChoiceChip(
            label: const Text('Padrão da categoria'),
            avatar: CircleAvatar(
              radius: 8,
              backgroundColor: corPadrao ?? Colors.grey,
            ),
            selected: selecionado == null,
            onSelected: (_) => aoMudar(null),
          ),
        for (var i = 0; i < CoresCalendario.paleta.length; i++)
          Tooltip(
            message: CoresCalendario.nomesPaleta[i],
            child: GestureDetector(
              onTap: () => aoMudar(i),
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: CoresCalendario.paleta[i].shade600,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selecionado == i ? Colors.black87 : Colors.white,
                    width: 3,
                  ),
                ),
                child: selecionado == i
                    ? const Icon(Icons.check, color: Colors.white, size: 20)
                    : null,
              ),
            ),
          ),
      ],
    );
  }
}

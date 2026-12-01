// ==========================
// ARQUIVO: tile_item_calendario.dart
// ==========================
//
// Linha (ListTile) que representa um ItemCalendario. É usada tanto na
// lista do dia selecionado quanto nos "Próximos compromissos" e na prévia
// da tela inicial, garantindo o mesmo visual (cor, ícone, categoria).

import 'package:flutter/material.dart';

import '../models/formato_data.dart';
import '../models/item_calendario.dart';

class TileItemCalendario extends StatelessWidget {
  final ItemCalendario item;

  /// Quando informado, mostra a data e a contagem de dias restantes
  /// (usado nas listas de "próximos"). Nulo = mostra uma setinha.
  final DateTime? hoje;

  final VoidCallback onTap;

  const TileItemCalendario({
    super.key,
    required this.item,
    required this.onTap,
    this.hoje,
  });

  @override
  Widget build(BuildContext context) {
    final mostrarPrazo = hoje != null;
    final subtitulo = mostrarPrazo
        ? '${FormatoData.dataBR(item.data)} • ${item.descricaoCurta}'
        : item.descricaoCurta;

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      leading: CircleAvatar(
        backgroundColor: item.cor.shade100,
        child: Icon(item.icone, color: item.cor.shade700, size: 22),
      ),
      title: Text(
        item.titulo,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
      subtitle: Text(subtitulo, maxLines: 2, overflow: TextOverflow.ellipsis),
      trailing: mostrarPrazo
          ? Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: item.cor.shade50,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: item.cor.shade300),
              ),
              child: Text(
                FormatoData.textoDias(item.diasAte(hoje!)),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: item.cor.shade800,
                ),
              ),
            )
          : const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }
}

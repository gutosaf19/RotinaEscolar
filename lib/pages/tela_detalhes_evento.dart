// ==========================
// ARQUIVO: tela_detalhes_evento.dart
// ==========================
//
// Mostra os DETALHES de qualquer item do calendário:
//   - Evento (SQLite)          -> pode ser editado e excluído (inclui as
//                                 "datas importantes", que são eventos);
//   - Tarefa com data (SQLite) -> mostra os dados e leva à tela de Tarefas;
//   - Feriado nacional (API)   -> somente leitura (vem da BrasilAPI).
//
// Ao fechar, devolve a data afetada (DateTime) se algo foi editado ou
// excluído, para a tela anterior recarregar os dados. Devolve null se nada
// mudou.

import 'package:flutter/material.dart';

import '../database/database_helper.dart';
import '../models/evento_model.dart';
import '../models/feriado_model.dart';
import '../models/formato_data.dart';
import '../models/item_calendario.dart';
import '../models/tarefa_model.dart';
import 'tela_adicionar_evento.dart';
import 'tela_tarefas_bd.dart';

class TelaDetalhesEvento extends StatefulWidget {
  final ItemCalendario item;

  const TelaDetalhesEvento({super.key, required this.item});

  @override
  State<TelaDetalhesEvento> createState() => _TelaDetalhesEventoState();
}

class _TelaDetalhesEventoState extends State<TelaDetalhesEvento> {
  final DatabaseHelper _db = DatabaseHelper.instance;

  bool _excluindo = false;

  ItemCalendario get _item => widget.item;

  bool get _editavel => _item.tipo == TipoItem.evento;

  // ======================
  // EDITAR
  // ======================
  Future<void> _editar() async {
    final salvo = await Navigator.push<DateTime>(
      context,
      MaterialPageRoute(
        builder: (_) => TelaAdicionarEvento(evento: _item.origem as EventoModel),
      ),
    );

    if (salvo == null || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Alterações salvas!')),
    );
    // Volta ao calendário, que recarrega os dados do SQLite.
    Navigator.pop(context, salvo);
  }

  // ======================
  // EXCLUIR
  // ======================
  Future<void> _excluir() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (contextoDialog) => AlertDialog(
        title: const Text('Excluir'),
        content: Text('Deseja excluir "${_item.titulo}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(contextoDialog, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(contextoDialog, true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );

    if (confirmar != true || !mounted) return;

    setState(() => _excluindo = true);
    try {
      await _db.excluirEvento((_item.origem as EventoModel).id!);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Excluído com sucesso!')),
      );
      Navigator.pop(context, _item.data);
    } catch (_) {
      if (!mounted) return;
      setState(() => _excluindo = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível excluir. Tente novamente.')),
      );
    }
  }

  // ======================
  // ABRIR TAREFAS (SQLite)
  // ======================
  Future<void> _gerenciarTarefas() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const TelaTarefasBD()),
    );
    // A tarefa pode ter sido alterada/excluída: avisa o calendário
    // para recarregar os dados.
    if (!mounted) return;
    Navigator.pop(context, _item.data);
  }

  // ======================
  // INTERFACE
  // ======================

  Widget _linha(IconData icone, String rotulo, String valor) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icone, size: 22, color: _item.cor.shade700),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  rotulo,
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                ),
                Text(valor, style: const TextStyle(fontSize: 16)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Linhas específicas de cada tipo de item.
  List<Widget> _linhasDoTipo() {
    final origem = _item.origem;
    final linhas = <Widget>[];

    if (origem is EventoModel) {
      linhas.add(_linha(Icons.category, 'Categoria', origem.categoria));
      if (origem.materia != null) {
        linhas.add(_linha(Icons.school, 'Matéria', origem.materia!));
      }
      linhas.add(_linha(Icons.flag, 'Prioridade', origem.prioridade));
      if (origem.descricao.isNotEmpty) {
        linhas.add(_linha(Icons.notes, 'Descrição', origem.descricao));
      }
    } else if (origem is TarefaModel) {
      linhas.add(_linha(Icons.school, 'Matéria', origem.materia));
      linhas.add(
        _linha(Icons.priority_high, 'Urgente', origem.urgente ? 'Sim' : 'Não'),
      );
    } else if (origem is Feriado) {
      linhas.add(_linha(Icons.flag, 'Tipo', 'Feriado ${origem.tipoFormatado}'));
      linhas.add(_linha(Icons.cloud_done, 'Fonte', 'BrasilAPI (feriados nacionais)'));
    }
    return linhas;
  }

  @override
  Widget build(BuildContext context) {
    final hoje = DateTime.now();
    final dias = _item.diasAte(hoje);
    final textoPrazo = dias < 0
        ? 'Já passou (${-dias} ${dias == -1 ? 'dia' : 'dias'} atrás)'
        : FormatoData.textoDias(dias);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detalhes'),
        actions: [
          if (_editavel) ...[
            IconButton(
              tooltip: 'Editar',
              icon: const Icon(Icons.edit),
              onPressed: _excluindo ? null : _editar,
            ),
            IconButton(
              tooltip: 'Excluir',
              icon: const Icon(Icons.delete),
              onPressed: _excluindo ? null : _excluir,
            ),
          ],
        ],
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Cartão de cabeçalho na cor do item.
              Card(
                elevation: 6,
                color: _item.cor.shade600,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 28,
                        backgroundColor: Colors.white,
                        child: Icon(_item.icone,
                            size: 30, color: _item.cor.shade700),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _item.titulo,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _item.rotulo,
                              style: const TextStyle(color: Colors.white70),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      _linha(Icons.event, 'Data',
                          FormatoData.dataLonga(_item.data)),
                      if (_item.horario != null && _item.horario!.isNotEmpty)
                        _linha(Icons.access_time, 'Horário', _item.horario!),
                      _linha(Icons.hourglass_bottom, 'Prazo', textoPrazo),
                      ..._linhasDoTipo(),
                    ],
                  ),
                ),
              ),
              if (_item.tipo == TipoItem.tarefa) ...[
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: _gerenciarTarefas,
                  icon: const Icon(Icons.storage),
                  label: const Text('Gerenciar em Tarefas (SQLite)'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

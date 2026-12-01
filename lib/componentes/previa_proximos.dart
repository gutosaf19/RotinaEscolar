// ==========================
// ARQUIVO: previa_proximos.dart
// ==========================
//
// Prévia exibida na TELA INICIAL com os próximos compromissos, separados
// em quatro grupos: eventos, provas, trabalhos e feriados.
//
// Os dados são reais:
//   - eventos / provas / trabalhos / tarefas com data -> SQLite;
//   - feriados -> BrasilAPI (com cache no AgendaService).
// Ao tocar em um item, abre a tela de detalhes. Se o usuário editar ou
// excluir algo lá, a prévia é recarregada automaticamente.

import 'package:flutter/material.dart';

import '../animacoes/transicao_fade.dart';
import '../models/item_calendario.dart';
import '../pages/tela_detalhes_evento.dart';
import '../services/agenda_service.dart';
import '../services/feriados_service.dart';
import 'tile_item_calendario.dart';

class PreviaProximos extends StatefulWidget {
  /// Chamado pelo botão "Abrir calendário".
  final VoidCallback aoAbrirCalendario;

  const PreviaProximos({super.key, required this.aoAbrirCalendario});

  @override
  State<PreviaProximos> createState() => _PreviaProximosState();
}

class _PreviaProximosState extends State<PreviaProximos> {
  final AgendaService _agenda = AgendaService.instance;

  // Quantos itens aparecem em cada grupo.
  static const int _itensPorGrupo = 2;

  List<ItemCalendario> _locais = [];
  bool _carregando = true;
  String? _erroLocais;
  String? _erroFeriados;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  /// Lê o SQLite e a BrasilAPI. Cada fonte tem seu próprio tratamento de
  /// erro: se a internet falhar, eventos e provas continuam aparecendo.
  Future<void> _carregar() async {
    final agora = DateTime.now();

    List<ItemCalendario> locais = [];
    String? erroLocais;
    String? erroFeriados;

    try {
      locais = await _agenda.proximosItensLocais(agora, limite: 100);
    } catch (_) {
      erroLocais = 'Não foi possível ler os compromissos salvos.';
    }

    try {
      await _agenda.feriadosDoAno(agora.year);
      if (_agenda.proximosFeriadosEmCache(agora).length < _itensPorGrupo) {
        await _agenda.feriadosDoAno(agora.year + 1);
      }
    } on FeriadosException catch (e) {
      erroFeriados = e.mensagem;
    } catch (_) {
      erroFeriados = 'Não foi possível consultar os feriados.';
    }

    if (!mounted) return;
    setState(() {
      _locais = locais;
      _erroLocais = erroLocais;
      _erroFeriados = erroFeriados;
      _carregando = false;
    });
  }

  Future<void> _abrirDetalhes(ItemCalendario item) async {
    final alterada = await Navigator.push<DateTime>(
      context,
      TransicaoFade<DateTime>(pagina: TelaDetalhesEvento(item: item)),
    );
    if (alterada != null && mounted) {
      await _carregar();
    }
  }

  /// Seção de um grupo (título colorido + até 2 itens ou mensagem).
  Widget _secao({
    required String titulo,
    required IconData icone,
    required MaterialColor cor,
    required List<ItemCalendario> itens,
    required String vazio,
    required DateTime hoje,
    String? erro,
  }) {
    final visiveis = itens.take(_itensPorGrupo).toList();

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icone, size: 20, color: cor.shade700),
              const SizedBox(width: 6),
              Text(
                titulo,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: cor.shade700,
                ),
              ),
            ],
          ),
          if (visiveis.isEmpty)
            Padding(
              padding: const EdgeInsets.only(left: 26, top: 4),
              child: Text(
                erro ?? vazio,
                style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
              ),
            )
          else
            ...visiveis.map(
              (item) => TileItemCalendario(
                item: item,
                hoje: hoje,
                onTap: () => _abrirDetalhes(item),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hoje = DateTime.now();

    final feriados = _agenda.proximosFeriadosEmCache(hoje);
    final eventos =
        _locais.where((i) => i.grupo == GrupoItem.evento).toList();
    final provas = _locais.where((i) => i.grupo == GrupoItem.prova).toList();
    final trabalhos =
        _locais.where((i) => i.grupo == GrupoItem.trabalho).toList();

    return Card(
      elevation: 6,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: _carregando
            ? const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.upcoming, color: Colors.indigo),
                      SizedBox(width: 8),
                      Text(
                        'Próximos compromissos',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  if (_erroLocais != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        _erroLocais!,
                        style: const TextStyle(color: Colors.redAccent),
                      ),
                    ),
                  _secao(
                    titulo: 'Próximos eventos',
                    icone: Icons.event,
                    cor: CoresCalendario.compromisso,
                    itens: eventos,
                    vazio: 'Nenhum evento agendado.',
                    hoje: hoje,
                  ),
                  _secao(
                    titulo: 'Próximas provas',
                    icone: Icons.quiz,
                    cor: CoresCalendario.prova,
                    itens: provas,
                    vazio: 'Nenhuma prova agendada.',
                    hoje: hoje,
                  ),
                  _secao(
                    titulo: 'Próximos trabalhos',
                    icone: Icons.assignment_turned_in,
                    cor: CoresCalendario.trabalho,
                    itens: trabalhos,
                    vazio: 'Nenhum trabalho agendado.',
                    hoje: hoje,
                  ),
                  _secao(
                    titulo: 'Próximos feriados',
                    icone: Icons.celebration,
                    cor: CoresCalendario.feriado,
                    itens: feriados,
                    vazio: 'Nenhum feriado próximo encontrado.',
                    erro: _erroFeriados,
                    hoje: hoje,
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: widget.aoAbrirCalendario,
                      icon: const Icon(Icons.calendar_today),
                      label: const Text('Abrir calendário'),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

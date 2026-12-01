// ==========================
// ARQUIVO: tela_calendario_escolar.dart
// ==========================
//
// Tela "Calendário Escolar": exibe os feriados nacionais do ano atual,
// obtidos em tempo real da BrasilAPI (através do FeriadosService).
//
// A tela trabalha com três estados:
//   - carregando: mostra um CircularProgressIndicator;
//   - sucesso:    mostra os próximos feriados em destaque + lista completa;
//   - erro:       mostra uma mensagem amigável e o botão "Tentar novamente".
//
// A tela NÃO faz requisição HTTP diretamente: ela apenas chama o serviço
// e desenha o resultado, mantendo a lógica de rede separada da interface.

import 'package:flutter/material.dart';

import '../models/feriado_model.dart';
import '../services/feriados_service.dart';

/// Possíveis estados da tela.
enum _EstadoTela { carregando, sucesso, erro }

class TelaCalendarioEscolar extends StatefulWidget {
  const TelaCalendarioEscolar({super.key});

  @override
  State<TelaCalendarioEscolar> createState() => _TelaCalendarioEscolarState();
}

class _TelaCalendarioEscolarState extends State<TelaCalendarioEscolar> {
  final FeriadosService _service = FeriadosService();

  // Um feriado é considerado "próximo" se ocorrer nos próximos 30 dias.
  static const int _diasProximos = 30;

  static const List<String> _meses = [
    'janeiro', 'fevereiro', 'março', 'abril', 'maio', 'junho',
    'julho', 'agosto', 'setembro', 'outubro', 'novembro', 'dezembro',
  ];

  // DateTime.weekday: 1 = segunda ... 7 = domingo.
  static const List<String> _diasSemana = [
    'Segunda-feira', 'Terça-feira', 'Quarta-feira', 'Quinta-feira',
    'Sexta-feira', 'Sábado', 'Domingo',
  ];

  _EstadoTela _estado = _EstadoTela.carregando;
  List<Feriado> _feriados = [];
  String _mensagemErro = '';

  // Ano identificado automaticamente a partir da data do aparelho.
  late final int _ano = DateTime.now().year;

  @override
  void initState() {
    super.initState();
    _carregarFeriados();
  }

  @override
  void dispose() {
    _service.dispose();
    super.dispose();
  }

  /// Busca os feriados na API e atualiza o estado da tela.
  /// É chamada ao abrir a tela, no botão de atualizar, no
  /// "puxar para atualizar" e no "Tentar novamente".
  Future<void> _carregarFeriados() async {
    setState(() => _estado = _EstadoTela.carregando);

    try {
      final feriados = await _service.buscarFeriados(_ano);

      // Se o usuário saiu da tela durante a requisição, não atualiza.
      if (!mounted) return;
      setState(() {
        _feriados = feriados;
        _estado = _EstadoTela.sucesso;
      });
    } on FeriadosException catch (e) {
      if (!mounted) return;
      setState(() {
        _mensagemErro = e.mensagem;
        _estado = _EstadoTela.erro;
      });
    } catch (_) {
      // Qualquer erro imprevisto também vira uma mensagem amigável.
      if (!mounted) return;
      setState(() {
        _mensagemErro = 'Ocorreu um erro inesperado. Tente novamente.';
        _estado = _EstadoTela.erro;
      });
    }
  }

  // ======================
  // FORMATAÇÃO
  // ======================

  String _dataCurta(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  String _dataLonga(DateTime d) =>
      '${_diasSemana[d.weekday - 1]}, ${d.day} de ${_meses[d.month - 1]}';

  String _textoDias(int dias) {
    if (dias == 0) return 'Hoje!';
    if (dias == 1) return 'Amanhã';
    return 'Em $dias dias';
  }

  // ======================
  // INTERFACE
  // ======================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Calendário Escolar'),
        actions: [
          // Botão para atualizar os dados da API manualmente.
          IconButton(
            tooltip: 'Atualizar',
            icon: const Icon(Icons.refresh),
            onPressed:
                _estado == _EstadoTela.carregando ? null : _carregarFeriados,
          ),
        ],
      ),
      body: _construirCorpo(),
    );
  }

  Widget _construirCorpo() {
    switch (_estado) {
      case _EstadoTela.carregando:
        return const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Buscando feriados...'),
            ],
          ),
        );

      case _EstadoTela.erro:
        return _construirErro();

      case _EstadoTela.sucesso:
        return _construirLista();
    }
  }

  /// Estado de erro: mensagem amigável + botão para tentar de novo.
  Widget _construirErro() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.wifi_off, size: 70, color: Colors.grey.shade600),
            const SizedBox(height: 16),
            const Text(
              'Ops! Algo deu errado',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Text(
              _mensagemErro,
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey.shade700),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _carregarFeriados,
              icon: const Icon(Icons.refresh),
              label: const Text('Tentar novamente'),
            ),
          ],
        ),
      ),
    );
  }

  /// Estado de sucesso: cabeçalho, destaque dos próximos e lista completa.
  Widget _construirLista() {
    final agora = DateTime.now();

    // Próximos feriados: de hoje até daqui a 30 dias.
    final proximos = _feriados.where((f) {
      final dias = f.diasAte(agora);
      return dias >= 0 && dias <= _diasProximos;
    }).toList();

    // RefreshIndicator permite "puxar para atualizar".
    return RefreshIndicator(
      onRefresh: _carregarFeriados,
      child: ListView(
        // Garante que dá para puxar mesmo com poucos itens.
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Feriados Nacionais $_ano',
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            'Dados da BrasilAPI • ${_feriados.length} feriados',
            style: TextStyle(color: Colors.grey.shade700),
          ),
          const SizedBox(height: 20),

          _construirDestaque(proximos, agora),

          const SizedBox(height: 24),
          const Text(
            'Todos os feriados',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),

          // Lista completa em ordem cronológica.
          ..._feriados.map((f) => _construirItem(f, agora, proximos)),
        ],
      ),
    );
  }

  /// Cartão de destaque no topo da tela.
  Widget _construirDestaque(List<Feriado> proximos, DateTime agora) {
    // Sem feriados nos próximos 30 dias: informa o usuário.
    if (proximos.isEmpty) {
      // Procura o próximo feriado do ano (mesmo que distante).
      final futuros = _feriados.where((f) => f.diasAte(agora) > 0).toList();
      final detalhe = futuros.isEmpty
          ? 'Não há mais feriados nacionais neste ano.'
          : 'O próximo é ${futuros.first.nome}, em ${_dataCurta(futuros.first.data)}.';

      return Card(
        child: ListTile(
          leading: const Icon(Icons.event_busy, color: Colors.grey, size: 36),
          title: Text('Nenhum feriado nos próximos $_diasProximos dias'),
          subtitle: Text(detalhe),
        ),
      );
    }

    return Card(
      elevation: 8,
      color: Colors.indigo,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.celebration, color: Colors.white),
                SizedBox(width: 8),
                Text(
                  'Próximos feriados',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...proximos.map(
              (f) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            f.nome,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            _dataLonga(f.data),
                            style: const TextStyle(color: Colors.white70),
                          ),
                        ],
                      ),
                    ),
                    Chip(
                      label: Text(_textoDias(f.diasAte(agora))),
                      backgroundColor: Colors.white,
                      labelStyle: const TextStyle(
                        color: Colors.indigo,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Item da lista completa. Próximos ficam destacados; passados, esmaecidos.
  Widget _construirItem(Feriado f, DateTime agora, List<Feriado> proximos) {
    final dias = f.diasAte(agora);
    final passou = dias < 0;
    final ehProximo = proximos.contains(f);

    return Card(
      color: ehProximo ? Colors.indigo.shade50 : null,
      shape: ehProximo
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: Colors.indigo, width: 1.5),
            )
          : null,
      child: ListTile(
        leading: Icon(
          passou
              ? Icons.check_circle
              : (ehProximo ? Icons.star : Icons.event),
          color: passou
              ? Colors.grey
              : (ehProximo ? Colors.indigo : Colors.indigo.shade300),
        ),
        title: Text(
          f.nome,
          style: TextStyle(
            fontWeight: ehProximo ? FontWeight.bold : FontWeight.normal,
            color: passou ? Colors.grey.shade600 : null,
          ),
        ),
        subtitle: Text(_dataLonga(f.data)),
        trailing: Text(
          _dataCurta(f.data),
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: passou ? Colors.grey.shade600 : Colors.indigo,
          ),
        ),
      ),
    );
  }
}

// ==========================
// ARQUIVO: tela_feriados_nacionais.dart
// ==========================
//
// Tela "Feriados Nacionais". Os dados vêm da BrasilAPI através do
// FeriadosService (nenhuma lista fixa no código). A tela mostra:
//   - título, ano consultado e quantidade de feriados;
//   - seção "Próximos feriados" (com dias restantes);
//   - calendário mensal navegável, com os feriados destacados;
//   - lista completa dos feriados do ano exibido.
//
// Como o calendário pode navegar para outros anos, a tela guarda em um
// cache (_cache) a lista de cada ano já consultado. Assim, cada ano é
// pedido à API uma única vez (a menos que o usuário atualize).

import 'dart:async';

import 'package:flutter/material.dart';

import '../componentes/calendario_mensal.dart';
import '../models/feriado_model.dart';
import '../models/item_calendario.dart';
import '../services/feriados_service.dart';

class TelaFeriadosNacionais extends StatefulWidget {
  const TelaFeriadosNacionais({super.key});

  @override
  State<TelaFeriadosNacionais> createState() => _TelaFeriadosNacionaisState();
}

class _TelaFeriadosNacionaisState extends State<TelaFeriadosNacionais>
    with WidgetsBindingObserver {
  // Serviço reutilizado (a requisição HTTP fica toda nele).
  final FeriadosService _service = FeriadosService();

  // Quantidade de "próximos feriados" exibidos.
  static const int _qtdProximos = 3;

  static const List<String> _meses = [
    'janeiro', 'fevereiro', 'março', 'abril', 'maio', 'junho',
    'julho', 'agosto', 'setembro', 'outubro', 'novembro', 'dezembro',
  ];

  // DateTime.weekday: 1 = segunda ... 7 = domingo.
  static const List<String> _diasSemana = [
    'Segunda-feira', 'Terça-feira', 'Quarta-feira', 'Quinta-feira',
    'Sexta-feira', 'Sábado', 'Domingo',
  ];

  // Feriados já baixados, por ano.
  final Map<int, List<Feriado>> _cache = {};
  // Anos com requisição em andamento (evita pedidos duplicados).
  final Set<int> _carregando = {};
  // Mensagem de erro por ano.
  final Map<int, String> _erros = {};

  late DateTime _mesExibido;
  DateTime? _diaSelecionado;

  // Timer que dispara na virada do dia para atualizar "dias restantes".
  Timer? _timerViradaDoDia;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final agora = DateTime.now();
    _mesExibido = DateTime(agora.year, agora.month);
    _garantirDadosDeReferencia();
    _agendarViradaDoDia();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timerViradaDoDia?.cancel();
    _service.dispose();
    super.dispose();
  }

  /// Quando o app volta do segundo plano, a data pode ter mudado:
  /// redesenha e confere se os dados de referência ainda servem.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      setState(() {});
      _garantirDadosDeReferencia();
      _agendarViradaDoDia();
    }
  }

  /// Agenda uma atualização para logo após a meia-noite.
  void _agendarViradaDoDia() {
    _timerViradaDoDia?.cancel();
    final agora = DateTime.now();
    final amanha = DateTime(agora.year, agora.month, agora.day + 1);
    _timerViradaDoDia = Timer(
      amanha.difference(agora) + const Duration(seconds: 1),
      () {
        if (!mounted) return;
        setState(() {}); // recalcula "hoje" e os dias restantes
        _garantirDadosDeReferencia();
        _agendarViradaDoDia();
      },
    );
  }

  // ======================
  // DADOS (BrasilAPI)
  // ======================

  /// Busca os feriados de [ano] (se ainda não estiverem no cache) e
  /// atualiza o estado da tela. [forcar] ignora o cache.
  Future<void> _carregarAno(int ano, {bool forcar = false}) async {
    if (_carregando.contains(ano)) return;
    if (!forcar && _cache.containsKey(ano)) return;

    setState(() {
      _carregando.add(ano);
      _erros.remove(ano);
    });

    try {
      final feriados = await _service.buscarFeriados(ano);
      if (!mounted) return;
      setState(() => _cache[ano] = feriados);
    } on FeriadosException catch (e) {
      if (!mounted) return;
      setState(() => _erros[ano] = e.mensagem);
    } catch (_) {
      if (!mounted) return;
      setState(() => _erros[ano] = 'Ocorreu um erro inesperado. Tente novamente.');
    } finally {
      if (mounted) setState(() => _carregando.remove(ano));
    }
  }

  /// Garante os dados necessários para os "Próximos feriados": o ano atual
  /// e, só se sobrarem poucos feriados neste ano, o ano seguinte.
  Future<void> _garantirDadosDeReferencia() async {
    final anoAtual = DateTime.now().year;
    await _carregarAno(anoAtual);
    if (!mounted) return;
    if (_cache.containsKey(anoAtual) &&
        _listaProximos(DateTime.now()).length < _qtdProximos) {
      await _carregarAno(anoAtual + 1);
    }
  }

  /// Atualização manual: descarta o cache e consulta a API novamente.
  Future<void> _atualizar() async {
    setState(() {
      _cache.clear();
      _erros.clear();
    });
    final anos = {DateTime.now().year, _mesExibido.year};
    await Future.wait(anos.map((a) => _carregarAno(a, forcar: true)));
    if (!mounted) return;
    await _garantirDadosDeReferencia();
  }

  /// Próximos feriados a partir de hoje (podem passar para o ano seguinte).
  List<Feriado> _listaProximos(DateTime agora) {
    final todos = <Feriado>[
      ...?_cache[agora.year],
      ...?_cache[agora.year + 1],
    ];
    return todos
        .where((f) => f.diasAte(agora) >= 0)
        .take(_qtdProximos)
        .toList();
  }

  // ======================
  // NAVEGAÇÃO NO CALENDÁRIO
  // ======================

  void _mudarMes(int delta) {
    final novo = DateTime(_mesExibido.year, _mesExibido.month + delta);
    setState(() {
      _mesExibido = novo;
      _diaSelecionado = null;
    });
    // Mudou de ano? Busca os feriados do novo ano (se ainda não tiver).
    _carregarAno(novo.year);
  }

  void _voltarParaHoje() {
    final agora = DateTime.now();
    setState(() {
      _mesExibido = DateTime(agora.year, agora.month);
      _diaSelecionado = agora;
    });
    _carregarAno(agora.year);
  }

  // ======================
  // FORMATAÇÃO
  // ======================

  /// Data no padrão brasileiro DD/MM/AAAA.
  String _dataBR(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  String _dataLonga(DateTime d) =>
      '${_diasSemana[d.weekday - 1]}, ${d.day} de ${_meses[d.month - 1]}';

  String _textoDias(int dias) {
    if (dias == 0) return 'Hoje!';
    if (dias == 1) return 'Falta 1 dia';
    return 'Faltam $dias dias';
  }

  // ======================
  // INTERFACE
  // ======================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Feriados Nacionais'),
        actions: [
          // Atualização manual dos dados da API.
          IconButton(
            tooltip: 'Atualizar',
            icon: const Icon(Icons.refresh),
            onPressed: _carregando.isEmpty ? _atualizar : null,
          ),
        ],
      ),
      body: _construirCorpo(),
    );
  }

  Widget _construirCorpo() {
    final anoAtual = DateTime.now().year;

    // Ainda sem dados do ano atual: carregando ou erro (tela cheia).
    if (!_cache.containsKey(anoAtual)) {
      if (_erros.containsKey(anoAtual) && !_carregando.contains(anoAtual)) {
        return _construirErro(_erros[anoAtual]!);
      }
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
    }

    return _construirConteudo();
  }

  Widget _construirErro(String mensagem) {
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
              mensagem,
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey.shade700),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _atualizar,
              icon: const Icon(Icons.refresh),
              label: const Text('Tentar novamente'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _construirConteudo() {
    final agora = DateTime.now();
    final anoExibido = _mesExibido.year;
    final feriadosAno = _cache[anoExibido];
    final proximos = _listaProximos(agora);

    // Feriados do mês exibido, indexados pelo dia (para o calendário).
    final feriadosDoMes = <int, Feriado>{};
    for (final f in feriadosAno ?? const <Feriado>[]) {
      if (f.data.month == _mesExibido.month) {
        feriadosDoMes.putIfAbsent(f.data.day, () => f);
      }
    }

    // Em telas largas (tablet) o conteúdo fica centralizado e limitado.
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: RefreshIndicator(
          onRefresh: _atualizar,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              const Text(
                'Feriados Nacionais',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(
                feriadosAno == null
                    ? 'Ano consultado: $anoExibido'
                    : 'Ano consultado: $anoExibido • '
                        '${feriadosAno.length} feriados encontrados',
                style: TextStyle(color: Colors.grey.shade700),
              ),
              const SizedBox(height: 16),

              _construirProximos(proximos, agora),
              const SizedBox(height: 16),

              _construirCalendario(feriadosDoMes, agora),
              _construirPainelDia(feriadosDoMes),

              const SizedBox(height: 16),
              Text(
                'Feriados de $anoExibido',
                style:
                    const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              if (feriadosAno == null)
                const Padding(
                  padding: EdgeInsets.all(8),
                  child: Text('Os feriados deste ano ainda não foram carregados.'),
                )
              else
                ...feriadosAno.map((f) => _construirItem(f, agora, proximos)),
            ],
          ),
        ),
      ),
    );
  }

  /// Seção destacada "Próximos feriados".
  Widget _construirProximos(List<Feriado> proximos, DateTime agora) {
    if (proximos.isEmpty) {
      return const Card(
        child: ListTile(
          leading: Icon(Icons.event_busy, color: Colors.grey, size: 36),
          title: Text('Próximos feriados'),
          subtitle: Text('Nenhum feriado próximo encontrado.'),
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
                            '${_dataBR(f.data)} • ${_diasSemana[f.data.weekday - 1]}',
                            style: const TextStyle(color: Colors.white70),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        _textoDias(f.diasAte(agora)),
                        style: const TextStyle(
                          color: Colors.indigo,
                          fontWeight: FontWeight.bold,
                        ),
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

  /// Cartão com o calendário mensal + estado de carregamento/erro do ano.
  Widget _construirCalendario(Map<int, Feriado> feriadosDoMes, DateTime agora) {
    final ano = _mesExibido.year;

    Widget status = const SizedBox.shrink();
    if (_carregando.contains(ano)) {
      status = const Padding(
        padding: EdgeInsets.only(top: 8),
        child: LinearProgressIndicator(),
      );
    } else if (_erros.containsKey(ano)) {
      status = Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Row(
          children: [
            const Icon(Icons.wifi_off, color: Colors.redAccent),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                _erros[ano]!,
                style: const TextStyle(color: Colors.redAccent),
              ),
            ),
            TextButton(
              onPressed: () => _carregarAno(ano),
              child: const Text('Tentar novamente'),
            ),
          ],
        ),
      );
    }

    // O CalendarioMensal trabalha com ItemCalendario (um tipo comum a
    // feriados, eventos e tarefas). Aqui cada feriado recebido da BrasilAPI
    // é convertido com ItemCalendario.deFeriado, e o resultado é agrupado
    // por dia do mês: dia -> lista de itens (neste caso, só feriados).
    final itensPorDia = <int, List<ItemCalendario>>{
      for (final entrada in feriadosDoMes.entries)
        entrada.key: [ItemCalendario.deFeriado(entrada.value)],
    };

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            CalendarioMensal(
              mes: _mesExibido,
              itensPorDia: itensPorDia,
              hoje: agora,
              selecionado: _diaSelecionado,
              aoSelecionarDia: (d) => setState(() => _diaSelecionado = d),
              aoMesAnterior: () => _mudarMes(-1),
              aoProximoMes: () => _mudarMes(1),
              aoVoltarHoje: _voltarParaHoje,
            ),
            status,
          ],
        ),
      ),
    );
  }

  /// Mostra o nome do feriado do dia selecionado (ou informa que não há).
  Widget _construirPainelDia(Map<int, Feriado> feriadosDoMes) {
    final dia = _diaSelecionado;
    if (dia == null || dia.year != _mesExibido.year ||
        dia.month != _mesExibido.month) {
      return const Padding(
        padding: EdgeInsets.only(top: 8),
        child: Text(
          'Toque em um dia para ver detalhes.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.grey),
        ),
      );
    }

    final feriado = feriadosDoMes[dia.day];
    if (feriado == null) {
      return Card(
        child: ListTile(
          leading: const Icon(Icons.event_available, color: Colors.grey),
          title: Text(_dataBR(dia)),
          subtitle: const Text('Não há feriado nacional neste dia.'),
        ),
      );
    }

    return Card(
      color: Colors.deepOrange.shade50,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Colors.deepOrange, width: 1.5),
      ),
      child: ListTile(
        leading: const Icon(Icons.celebration, color: Colors.deepOrange),
        title: Text(
          feriado.nome,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          '${_dataLonga(feriado.data)} • Feriado ${feriado.tipoFormatado}',
        ),
      ),
    );
  }

  /// Item da lista de feriados. Próximos ficam destacados; passados, cinza.
  Widget _construirItem(Feriado f, DateTime agora, List<Feriado> proximos) {
    final passou = f.diasAte(agora) < 0;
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
          passou ? Icons.check_circle : (ehProximo ? Icons.star : Icons.event),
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
        subtitle: Text('${_diasSemana[f.data.weekday - 1]} • ${f.tipoFormatado}'),
        trailing: Text(
          _dataBR(f.data),
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: passou ? Colors.grey.shade600 : Colors.indigo,
          ),
        ),
      ),
    );
  }
}

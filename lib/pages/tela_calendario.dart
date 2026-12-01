// ==========================
// ARQUIVO: tela_calendario.dart
// ==========================
//
// Tela "Calendário Escolar": calendário mensal interativo que reúne
//   - eventos, tarefas com data e datas importantes  -> SQLite;
//   - feriados nacionais                              -> BrasilAPI.
//
// A tela guarda o mês exibido e o dia selecionado. Sempre que algo muda
// (novo evento, edição, exclusão, troca de mês), os dados são relidos do
// banco e o calendário é redesenhado, então as marcações coloridas
// refletem exatamente o que está salvo.
//
// Toda a leitura de dados é feita pelo AgendaService; esta tela só cuida
// de estado e interface.

import 'dart:async';

import 'package:flutter/material.dart';

import '../animacoes/transicao_fade.dart';
import '../componentes/calendario_mensal.dart';
import '../componentes/tile_item_calendario.dart';
import '../models/evento_model.dart';
import '../models/feriado_model.dart';
import '../models/formato_data.dart';
import '../models/item_calendario.dart';
import '../services/agenda_service.dart';
import '../services/feriados_service.dart';
import 'tela_detalhes_evento.dart';
import 'tela_adicionar_evento.dart';

class TelaCalendario extends StatefulWidget {
  const TelaCalendario({super.key});

  @override
  State<TelaCalendario> createState() => _TelaCalendarioState();
}

class _TelaCalendarioState extends State<TelaCalendario>
    with WidgetsBindingObserver {
  final AgendaService _agenda = AgendaService.instance;

  // Quantidade de itens em "Próximos compromissos".
  static const int _qtdProximos = 8;

  late DateTime _mesExibido;
  late DateTime _diaSelecionado;

  // Dados locais (SQLite) do mês exibido e dos próximos compromissos.
  List<ItemCalendario> _locaisDoMes = [];
  List<ItemCalendario> _locaisProximos = [];
  bool _carregandoLocais = true;
  String? _erroLocais;

  // Identifica a carga mais recente (evita que uma resposta antiga
  // sobrescreva uma mais nova quando o usuário troca de mês rápido).
  int _tokenCarga = 0;

  // Estado dos feriados (BrasilAPI), por ano.
  final Set<int> _carregandoFeriados = {};
  final Map<int, String> _errosFeriados = {};

  // Dispara na virada do dia para atualizar "hoje" e os dias restantes.
  Timer? _timerViradaDoDia;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    final agora = DateTime.now();
    _mesExibido = DateTime(agora.year, agora.month);
    _diaSelecionado = FormatoData.somenteData(agora);

    // Carrega os dados assim que a primeira tela for desenhada.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _recarregarTudo();
    });
    _agendarViradaDoDia();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timerViradaDoDia?.cancel();
    super.dispose();
  }

  /// Quando o app volta do segundo plano a data pode ter mudado.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      setState(() {});
      _carregarProximos();
      _garantirFeriadosDeReferencia();
      _agendarViradaDoDia();
    }
  }

  void _agendarViradaDoDia() {
    _timerViradaDoDia?.cancel();
    final agora = DateTime.now();
    final amanha = DateTime(agora.year, agora.month, agora.day + 1);
    _timerViradaDoDia = Timer(
      amanha.difference(agora) + const Duration(seconds: 1),
      () {
        if (!mounted) return;
        setState(() {});
        _carregarProximos();
        _garantirFeriadosDeReferencia();
        _agendarViradaDoDia();
      },
    );
  }

  // ======================
  // CARREGAMENTO DE DADOS
  // ======================

  /// Recarrega SQLite e garante os feriados necessários.
  Future<void> _recarregarTudo() async {
    await _carregarLocais();
    if (!mounted) return;
    _carregarFeriados(_mesExibido.year);
    _garantirFeriadosDeReferencia();
  }

  /// Lê do SQLite os itens do mês exibido e os próximos compromissos.
  Future<void> _carregarLocais() async {
    final token = ++_tokenCarga;
    final mes = _mesExibido;

    setState(() {
      _carregandoLocais = true;
      _erroLocais = null;
    });

    try {
      final doMes = await _agenda.itensLocaisDoMes(mes.year, mes.month);
      final proximos = await _agenda.proximosItensLocais(DateTime.now());

      // Ignora a resposta se a tela fechou ou se já há uma carga mais nova.
      if (!mounted || token != _tokenCarga) return;
      setState(() {
        _locaisDoMes = doMes;
        _locaisProximos = proximos;
        _carregandoLocais = false;
      });
    } catch (_) {
      if (!mounted || token != _tokenCarga) return;
      setState(() {
        _erroLocais = 'Não foi possível ler os compromissos salvos no aparelho.';
        _carregandoLocais = false;
      });
    }
  }

  /// Atualiza apenas a lista de próximos compromissos (SQLite).
  Future<void> _carregarProximos() async {
    try {
      final proximos = await _agenda.proximosItensLocais(DateTime.now());
      if (!mounted) return;
      setState(() => _locaisProximos = proximos);
    } catch (_) {
      // Mantém a lista anterior; o erro principal é tratado em _carregarLocais.
    }
  }

  /// Busca os feriados de [ano] na BrasilAPI (usa cache se já tiver).
  Future<void> _carregarFeriados(int ano, {bool forcar = false}) async {
    if (_carregandoFeriados.contains(ano)) return;
    if (!forcar && _agenda.feriadosEmCache(ano) != null) return;

    setState(() {
      _carregandoFeriados.add(ano);
      _errosFeriados.remove(ano);
    });

    try {
      await _agenda.feriadosDoAno(ano, forcar: forcar);
    } on FeriadosException catch (e) {
      if (!mounted) return;
      setState(() => _errosFeriados[ano] = e.mensagem);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errosFeriados[ano] = 'Ocorreu um erro inesperado. Tente novamente.';
      });
    } finally {
      if (mounted) setState(() => _carregandoFeriados.remove(ano));
    }
  }

  /// Garante os feriados usados em "Próximos compromissos": o ano atual e,
  /// se sobrarem poucos neste ano, o ano seguinte.
  Future<void> _garantirFeriadosDeReferencia() async {
    final agora = DateTime.now();
    await _carregarFeriados(agora.year);
    if (!mounted) return;
    if (_agenda.proximosFeriadosEmCache(agora).length < 3) {
      await _carregarFeriados(agora.year + 1);
    }
  }

  /// Botão "Atualizar": relê o SQLite e consulta a BrasilAPI novamente.
  Future<void> _atualizar() async {
    final anos = {DateTime.now().year, _mesExibido.year};
    await Future.wait([
      _carregarLocais(),
      ...anos.map((a) => _carregarFeriados(a, forcar: true)),
    ]);
    if (!mounted) return;
    await _garantirFeriadosDeReferencia();
  }

  // ======================
  // MONTAGEM DOS DADOS DO CALENDÁRIO
  // ======================

  /// Junta SQLite + feriados da API em um mapa dia -> itens do mês exibido.
  Map<int, List<ItemCalendario>> _itensPorDia() {
    final mapa = <int, List<ItemCalendario>>{};

    void adicionar(ItemCalendario item) {
      if (item.data.year == _mesExibido.year &&
          item.data.month == _mesExibido.month) {
        mapa.putIfAbsent(item.data.day, () => []).add(item);
      }
    }

    _locaisDoMes.forEach(adicionar);
    final feriados = _agenda.feriadosEmCache(_mesExibido.year);
    if (feriados != null) {
      for (final Feriado f in feriados) {
        adicionar(ItemCalendario.deFeriado(f));
      }
    }

    for (final lista in mapa.values) {
      lista.sort(ItemCalendario.comparar);
    }
    return mapa;
  }

  /// Próximos compromissos (SQLite + feriados), por proximidade da data.
  List<ItemCalendario> _listaProximos(DateTime hoje) {
    final todos = <ItemCalendario>[
      ..._locaisProximos.where((i) => i.diasAte(hoje) >= 0),
      ..._agenda.proximosFeriadosEmCache(hoje),
    ]..sort(ItemCalendario.comparar);
    return todos.take(_qtdProximos).toList();
  }

  // ======================
  // NAVEGAÇÃO / AÇÕES
  // ======================

  void _mudarMes(int delta) {
    final novo = DateTime(_mesExibido.year, _mesExibido.month + delta);
    final hoje = DateTime.now();
    setState(() {
      _mesExibido = novo;
      // Seleciona o dia 1 (ou hoje, se o mês for o atual).
      _diaSelecionado = (novo.year == hoje.year && novo.month == hoje.month)
          ? FormatoData.somenteData(hoje)
          : DateTime(novo.year, novo.month, 1);
    });
    _carregarLocais();
    // Se mudou de ano, busca os feriados do novo ano na BrasilAPI.
    _carregarFeriados(novo.year);
  }

  /// Vai direto para uma data (mês + seleção) e recarrega os dados.
  Future<void> _irParaData(DateTime data) async {
    setState(() {
      _mesExibido = DateTime(data.year, data.month);
      _diaSelecionado = FormatoData.somenteData(data);
    });
    await _carregarLocais();
    if (!mounted) return;
    _carregarFeriados(data.year);
  }

  Future<void> _novoEvento() async {
    final salvo = await Navigator.push<DateTime>(
      context,
      MaterialPageRoute(
        builder: (_) => TelaAdicionarEvento(dataInicial: _diaSelecionado),
      ),
    );
    if (salvo == null || !mounted) return;
    await _irParaData(salvo); // mostra o evento imediatamente na data
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Evento salvo no calendário!')),
    );
  }

  Future<void> _novaDataImportante() async {
    final salvo = await Navigator.push<DateTime>(
      context,
      MaterialPageRoute(
        builder: (_) => TelaAdicionarEvento(
          dataInicial: _diaSelecionado,
          categoriaInicial: EventoModel.categoriaDataImportante,
        ),
      ),
    );
    if (salvo == null || !mounted) return;
    await _irParaData(salvo);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Data importante marcada!')),
    );
  }

  Future<void> _abrirDetalhes(ItemCalendario item) async {
    final alterada = await Navigator.push<DateTime>(
      context,
      TransicaoFade<DateTime>(pagina: TelaDetalhesEvento(item: item)),
    );
    if (alterada == null || !mounted) return;
    // Editou ou excluiu: recarrega do SQLite (marcações atualizam sozinhas).
    await _carregarLocais();
  }

  /// Lista todos os feriados do ano exibido (dados da BrasilAPI).
  void _mostrarFeriadosDoAno() {
    final ano = _mesExibido.year;
    final feriados = _agenda.feriadosEmCache(ano);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (contextoSheet) {
        final altura = MediaQuery.of(contextoSheet).size.height * 0.7;
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: altura),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    feriados == null
                        ? 'Feriados nacionais $ano'
                        : 'Feriados nacionais $ano • ${feriados.length} feriados',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                if (feriados == null)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'Os feriados deste ano ainda não foram carregados. '
                      'Verifique a conexão e toque em Atualizar.',
                      textAlign: TextAlign.center,
                    ),
                  )
                else
                  Flexible(
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: feriados.length,
                      itemBuilder: (context, indice) {
                        final f = feriados[indice];
                        return ListTile(
                          leading: CircleAvatar(
                            backgroundColor: CoresCalendario.feriado.shade100,
                            child: Icon(
                              Icons.celebration,
                              color: CoresCalendario.feriado.shade700,
                            ),
                          ),
                          title: Text(f.nome),
                          subtitle: Text(FormatoData.diaSemanaCompleto(f.data)),
                          trailing: Text(
                            FormatoData.dataBR(f.data),
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          // Toque: vai para a data no calendário.
                          onTap: () {
                            Navigator.pop(contextoSheet);
                            _irParaData(f.data);
                          },
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ======================
  // INTERFACE
  // ======================

  @override
  Widget build(BuildContext context) {
    final carregando = _carregandoLocais || _carregandoFeriados.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Calendário Escolar'),
        actions: [
          IconButton(
            tooltip: 'Feriados do ano',
            icon: const Icon(Icons.celebration),
            onPressed: _mostrarFeriadosDoAno,
          ),
          IconButton(
            tooltip: 'Atualizar',
            icon: const Icon(Icons.refresh),
            onPressed: carregando ? null : _atualizar,
          ),
        ],
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          // Em telas largas (tablet) o conteúdo fica centralizado.
          constraints: const BoxConstraints(maxWidth: 640),
          child: RefreshIndicator(
            onRefresh: _atualizar,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              // Espaço extra no fim para o botão flutuante não cobrir itens.
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              children: [
                _construirCartaoCalendario(),
                const SizedBox(height: 12),
                _construirPainelDia(),
                const SizedBox(height: 16),
                _construirProximos(),
              ],
            ),
          ),
        ),
      ),
      // Botão visível para adicionar evento.
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _novoEvento,
        icon: const Icon(Icons.add),
        label: const Text('Novo evento'),
      ),
    );
  }

  /// Cartão com o calendário, legenda e estado dos feriados.
  Widget _construirCartaoCalendario() {
    final hoje = DateTime.now();

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            CalendarioMensal(
              mes: _mesExibido,
              itensPorDia: _itensPorDia(),
              hoje: hoje,
              selecionado: _diaSelecionado,
              aoSelecionarDia: (d) => setState(() => _diaSelecionado = d),
              aoMesAnterior: () => _mudarMes(-1),
              aoProximoMes: () => _mudarMes(1),
              aoVoltarHoje: () => _irParaData(DateTime.now()),
            ),
            if (_carregandoLocais) const LinearProgressIndicator(),
            if (_erroLocais != null) _construirAviso(_erroLocais!, _carregarLocais),
            _construirStatusFeriados(),
            const Divider(height: 24),
            const Align(
              alignment: Alignment.centerLeft,
              child: LegendaCalendario(),
            ),
          ],
        ),
      ),
    );
  }

  /// Linha de aviso vermelho com botão "Tentar novamente".
  Widget _construirAviso(String mensagem, VoidCallback aoTentar) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        children: [
          const Icon(Icons.wifi_off, color: Colors.redAccent),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              mensagem,
              style: const TextStyle(color: Colors.redAccent),
            ),
          ),
          TextButton(onPressed: aoTentar, child: const Text('Tentar novamente')),
        ],
      ),
    );
  }

  /// Estado dos feriados do ano exibido: carregando, erro ou resumo.
  Widget _construirStatusFeriados() {
    final ano = _mesExibido.year;

    if (_carregandoFeriados.contains(ano)) {
      return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const LinearProgressIndicator(),
            const SizedBox(height: 4),
            Text(
              'Buscando feriados de $ano na BrasilAPI...',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
            ),
          ],
        ),
      );
    }

    final erro = _errosFeriados[ano];
    if (erro != null) {
      return _construirAviso(erro, () => _carregarFeriados(ano, forcar: true));
    }

    final feriados = _agenda.feriadosEmCache(ano);
    if (feriados == null) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text(
        'Ano consultado: $ano • ${feriados.length} feriados nacionais (BrasilAPI)',
        style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
      ),
    );
  }

  /// Seção abaixo do calendário: compromissos do dia selecionado.
  Widget _construirPainelDia() {
    final itens = _itensPorDia()[_diaSelecionado.day] ?? const <ItemCalendario>[];
    final ehHoje = FormatoData.iso(_diaSelecionado) ==
        FormatoData.iso(DateTime.now());

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.event_note, color: Colors.indigo),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    FormatoData.dataLonga(_diaSelecionado),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                if (ehHoje)
                  Chip(
                    label: const Text('Hoje'),
                    backgroundColor: Colors.indigo.shade50,
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
            const SizedBox(height: 4),
            if (itens.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  'Nenhum compromisso neste dia.',
                  style: TextStyle(color: Colors.grey.shade700),
                ),
              )
            else
              ...itens.map(
                (item) => TileItemCalendario(
                  item: item,
                  onTap: () => _abrirDetalhes(item),
                ),
              ),
            Wrap(
              spacing: 8,
              children: [
                TextButton.icon(
                  onPressed: _novoEvento,
                  icon: const Icon(Icons.add),
                  label: const Text('Evento neste dia'),
                ),
                TextButton.icon(
                  onPressed: _novaDataImportante,
                  icon: const Icon(Icons.star_border),
                  label: const Text('Marcar data importante'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Lista de próximos compromissos ordenados por proximidade.
  Widget _construirProximos() {
    final hoje = DateTime.now();
    final proximos = _listaProximos(hoje);

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.upcoming, color: Colors.indigo),
                SizedBox(width: 8),
                Text(
                  'Próximos compromissos',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 4),
            if (proximos.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  'Nenhum compromisso ou feriado próximo encontrado.',
                  style: TextStyle(color: Colors.grey.shade700),
                ),
              )
            else
              ...proximos.map(
                (item) => TileItemCalendario(
                  item: item,
                  hoje: hoje,
                  onTap: () => _abrirDetalhes(item),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

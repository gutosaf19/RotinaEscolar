// ==========================
// ARQUIVO: agenda_service.dart
// ==========================
//
// Junta, em um só lugar, as duas fontes de dados do Calendário Escolar:
//
//   1) SQLite  (DatabaseHelper): eventos (inclusive datas importantes) e
//      tarefas com data, cadastrados pelo usuário;
//   2) BrasilAPI (FeriadosService): feriados nacionais.
//
// A tela do calendário e a prévia da tela inicial usam este serviço, assim
// a lógica não é repetida e os feriados de cada ano são pedidos à internet
// UMA única vez (ficam em cache enquanto o aplicativo está aberto).
//
// Os feriados NUNCA são gravados no banco como eventos do usuário: eles
// existem apenas em memória e são buscados novamente na API quando o app
// é reaberto ou quando o usuário toca em "Atualizar".

import '../database/database_helper.dart';
import '../models/evento_model.dart';
import '../models/feriado_model.dart';
import '../models/formato_data.dart';
import '../models/item_calendario.dart';
import '../models/tarefa_model.dart';
import 'feriados_service.dart';

class AgendaService {
  AgendaService._();
  static final AgendaService instance = AgendaService._();

  final DatabaseHelper _db = DatabaseHelper.instance;

  // Serviço HTTP já existente (BrasilAPI). Reutilizado, sem duplicar código.
  final FeriadosService _feriadosService = FeriadosService();

  // Cache em memória: ano -> lista de feriados.
  final Map<int, List<Feriado>> _cacheFeriados = {};

  // ======================
  // FERIADOS (BrasilAPI)
  // ======================

  /// Feriados já baixados de [ano] (ou null se ainda não foram buscados).
  List<Feriado>? feriadosEmCache(int ano) => _cacheFeriados[ano];

  /// Devolve os feriados de [ano]. Usa o cache, a menos que [forcar] seja
  /// true (botão "Atualizar"). Lança [FeriadosException] com mensagem
  /// amigável se a API falhar ou não houver internet.
  Future<List<Feriado>> feriadosDoAno(int ano, {bool forcar = false}) async {
    if (!forcar && _cacheFeriados.containsKey(ano)) {
      return _cacheFeriados[ano]!;
    }
    final feriados = await _feriadosService.buscarFeriados(ano);
    _cacheFeriados[ano] = feriados;
    return feriados;
  }

  /// Descarta o cache de feriados.
  void limparCacheFeriados() => _cacheFeriados.clear();

  /// Feriados em cache a partir de [hoje] (ano atual e seguinte).
  List<ItemCalendario> proximosFeriadosEmCache(DateTime hoje) {
    final todos = <Feriado>[
      ...?_cacheFeriados[hoje.year],
      ...?_cacheFeriados[hoje.year + 1],
    ];
    return todos
        .map(ItemCalendario.deFeriado)
        .where((i) => i.diasAte(hoje) >= 0)
        .toList();
  }

  // ======================
  // DADOS LOCAIS (SQLite)
  // ======================

  /// Eventos (e datas importantes) e tarefas com data do [mes]/[ano].
  Future<List<ItemCalendario>> itensLocaisDoMes(int ano, int mes) async {
    final eventos = await _db.buscarEventosPorMes(ano, mes);
    final tarefas = await _db.listarTarefasPorPeriodo(
      DateTime(ano, mes, 1),
      DateTime(ano, mes + 1, 0),
    );
    return _montar(eventos: eventos, tarefas: tarefas);
  }

  /// Próximos compromissos locais (a partir de [hoje], inclusive).
  Future<List<ItemCalendario>> proximosItensLocais(
    DateTime hoje, {
    int limite = 50,
  }) async {
    final inicio = FormatoData.somenteData(hoje);
    final eventos = await _db.listarProximosEventos(inicio, limite: limite);
    final tarefas = await _db.listarTarefasAPartirDe(inicio, limite: limite);
    return _montar(eventos: eventos, tarefas: tarefas);
  }

  /// Converte os objetos do banco em ItemCalendario, já ordenados.
  List<ItemCalendario> _montar({
    required List<EventoModel> eventos,
    required List<TarefaModel> tarefas,
  }) {
    final itens = <ItemCalendario>[
      for (final e in eventos) ItemCalendario.deEvento(e),
    ];

    // Evita mostrar duas vezes o mesmo compromisso: se existe um evento no
    // mesmo dia com o mesmo título de uma tarefa, só o evento é exibido.
    String chave(DateTime d, String titulo) =>
        '${FormatoData.iso(d)}|${titulo.trim().toLowerCase()}';
    final chavesDeEventos = {
      for (final e in eventos) chave(e.data, e.titulo),
    };

    for (final t in tarefas) {
      // Só entram tarefas com data válida (as antigas, sem data, ficam
      // apenas na tela de Tarefas).
      final data = FormatoData.tentarParse(t.data);
      if (data == null) continue;
      if (chavesDeEventos.contains(chave(data, t.titulo))) continue;
      itens.add(ItemCalendario.deTarefa(t, data));
    }

    itens.sort(ItemCalendario.comparar);
    return itens;
  }
}

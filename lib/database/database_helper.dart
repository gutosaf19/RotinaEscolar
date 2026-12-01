// ==========================
// ARQUIVO: database_helper.dart
// ==========================
//
// Classe responsável por toda a comunicação com o banco de dados
// SQLite do aplicativo, utilizando os pacotes `sqflite` e `path`.
// Implementa o padrão Singleton: existe apenas UMA instância do
// banco em toda a aplicação, evitando abrir múltiplas conexões.
//
// Aqui estão implementadas as 4 operações do CRUD para a tabela
// "tarefas": Create (inserirTarefa), Read (listarTarefas),
// Update (atualizarTarefa) e Delete (removerTarefa).
//
// A partir da versão 2 do banco, o MESMO arquivo (organizador_escolar.db)
// também guarda o Calendário Escolar:
//   - tabela "eventos": provas, trabalhos, atividades, lembretes e também
//     as "datas importantes" (diferenciadas pela categoria) - CRUD completo;
//   - coluna "data" (opcional) na tabela "tarefas", para que as tarefas
//     possam aparecer em um dia específico do calendário.
//
// MIGRAÇÃO (onUpgrade): quem já tinha o app instalado (banco versão 1)
// recebe as novidades SEM perder nenhuma tarefa cadastrada.

import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

import '../models/evento_model.dart';
import '../models/formato_data.dart';
import '../models/tarefa_model.dart';

class DatabaseHelper {
  // Construtor privado + instância estática única (Singleton).
  DatabaseHelper._construtorInterno();
  static final DatabaseHelper instance =
      DatabaseHelper._construtorInterno();

  static Database? _database;

  // Versão atual do esquema do banco. Sempre que a estrutura mudar,
  // este número deve ser incrementado e o onUpgrade atualizado.
  //   1 = apenas a tabela "tarefas"
  //   2 = + coluna "data" em tarefas, + tabela "eventos"
  //   3 = + coluna "criado_em" em eventos; as datas importantes passam a
  //       ficar na própria tabela "eventos" (categoria "Data importante")
  static const int _versaoBanco = 3;

  static const String _nomeTabela = 'tarefas';
  static const String _tabelaEventos = 'eventos';

  /// Retorna a instância do banco, criando-a caso ainda não exista.
  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _inicializarBanco();
    return _database!;
  }

  /// Abre (ou cria, caso não exista) o arquivo do banco de dados
  /// SQLite dentro do diretório padrão de bancos do dispositivo.
  Future<Database> _inicializarBanco() async {
    final String caminhoBanco = join(
      await getDatabasesPath(),
      'organizador_escolar.db',
    );

    return await openDatabase(
      caminhoBanco,
      version: _versaoBanco,
      onCreate: _criarTabelas,
      onUpgrade: _atualizarBanco,
    );
  }

  /// Executado apenas na primeira vez em que o banco é criado.
  /// Cria a tabela "tarefas" (já com a coluna "data") e as tabelas do
  /// Calendário Escolar.
  Future<void> _criarTabelas(Database db, int versao) async {
    await db.execute('''
      CREATE TABLE $_nomeTabela(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        titulo TEXT NOT NULL,
        materia TEXT NOT NULL,
        urgente INTEGER NOT NULL,
        dia TEXT NOT NULL,
        data TEXT
      )
    ''');
    await _criarTabelasCalendario(db);
  }

  /// Cria a tabela "eventos".
  /// A data é guardada em texto ISO ("2026-11-30"), formato que o SQLite
  /// consegue ordenar e comparar corretamente (BETWEEN, >=, <=).
  Future<void> _criarTabelasCalendario(Database db) async {
    await db.execute('''
      CREATE TABLE $_tabelaEventos(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        titulo TEXT NOT NULL,
        descricao TEXT,
        categoria TEXT NOT NULL,
        materia TEXT,
        data TEXT NOT NULL,
        horario TEXT,
        prioridade TEXT,
        cor INTEGER,
        criado_em TEXT
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_eventos_data ON $_tabelaEventos(data)',
    );
  }

  /// MIGRAÇÃO: executado quando o app é atualizado e o banco do aparelho
  /// está em uma versão menor que [_versaoBanco].
  /// Nada é apagado: apenas se ACRESCENTAM colunas/tabelas, então as
  /// tarefas já cadastradas continuam intactas.
  ///   - versão 1 -> 3: acrescenta "data" em tarefas e cria "eventos";
  ///   - versão 2 -> 3: acrescenta "criado_em" em eventos e leva as
  ///     "datas importantes" (tabela da versão 2) para dentro de "eventos".
  Future<void> _atualizarBanco(
    Database db,
    int versaoAntiga,
    int versaoNova,
  ) async {
    if (versaoAntiga < 2) {
      // Tarefas antigas ficam com data nula (continuam usando "dia").
      await db.execute('ALTER TABLE $_nomeTabela ADD COLUMN data TEXT');
      await _criarTabelasCalendario(db);
    } else if (versaoAntiga < 3) {
      await db.execute('ALTER TABLE $_tabelaEventos ADD COLUMN criado_em TEXT');

      // Se existir a tabela "datas_importantes" (build da versão 2), copia
      // os registros para "eventos" com a categoria "Data importante".
      final existe = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type = 'table' "
        "AND name = 'datas_importantes'",
      );
      if (existe.isNotEmpty) {
        await db.execute('''
          INSERT INTO $_tabelaEventos
            (titulo, descricao, categoria, materia, data, horario,
             prioridade, cor, criado_em)
          SELECT nome, descricao, '${EventoModel.categoriaDataImportante}',
                 NULL, data, NULL, 'Média', cor, datetime('now')
          FROM datas_importantes
        ''');
        await db.execute('DROP TABLE datas_importantes');
      }
    }
  }

  // ======================
  // CREATE - Cadastrar
  // ======================
  Future<int> inserirTarefa(TarefaModel tarefa) async {
    final db = await database;
    // Remove o "id" do Map para que o SQLite gere um novo automaticamente.
    final mapa = tarefa.toMap()..remove('id');
    return await db.insert(
      _nomeTabela,
      mapa,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // ======================
  // READ - Listar
  // ======================
  Future<List<TarefaModel>> listarTarefas() async {
    final db = await database;
    final List<Map<String, dynamic>> resultado = await db.query(
      _nomeTabela,
      orderBy: 'id DESC',
    );
    return resultado.map((map) => TarefaModel.fromMap(map)).toList();
  }

  // ======================
  // UPDATE - Editar
  // ======================
  Future<int> atualizarTarefa(TarefaModel tarefa) async {
    final db = await database;
    return await db.update(
      _nomeTabela,
      tarefa.toMap(),
      where: 'id = ?',
      whereArgs: [tarefa.id],
    );
  }

  // ======================
  // DELETE - Excluir
  // ======================
  Future<int> removerTarefa(int id) async {
    final db = await database;
    return await db.delete(
      _nomeTabela,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // ======================================================
  // TAREFAS COM DATA (usadas pelo calendário)
  // ======================================================

  /// Tarefas cuja data está entre [inicio] e [fim] (inclusive).
  Future<List<TarefaModel>> listarTarefasPorPeriodo(
    DateTime inicio,
    DateTime fim,
  ) async {
    final db = await database;
    final resultado = await db.query(
      _nomeTabela,
      where: 'data IS NOT NULL AND data >= ? AND data <= ?',
      whereArgs: [FormatoData.iso(inicio), FormatoData.iso(fim)],
      orderBy: 'data ASC, id ASC',
    );
    return resultado.map((m) => TarefaModel.fromMap(m)).toList();
  }

  /// Tarefas com data a partir de [inicio] (para os "próximos compromissos").
  Future<List<TarefaModel>> listarTarefasAPartirDe(
    DateTime inicio, {
    int limite = 50,
  }) async {
    final db = await database;
    final resultado = await db.query(
      _nomeTabela,
      where: 'data IS NOT NULL AND data >= ?',
      whereArgs: [FormatoData.iso(inicio)],
      orderBy: 'data ASC, id ASC',
      limit: limite,
    );
    return resultado.map((m) => TarefaModel.fromMap(m)).toList();
  }

  // ======================================================
  // EVENTOS - CRUD completo
  // (inclui as "datas importantes": categoria "Data importante")
  // ======================================================

  /// CREATE - Cadastra um evento e devolve o id gerado pelo SQLite.
  /// A coluna "criado_em" é preenchida automaticamente.
  Future<int> inserirEvento(EventoModel evento) async {
    final db = await database;
    final mapa = evento.toMap()
      ..remove('id')
      ..['criado_em'] = DateTime.now().toIso8601String();
    return await db.insert(_tabelaEventos, mapa);
  }

  /// READ - Todos os eventos, do mais antigo para o mais novo.
  Future<List<EventoModel>> listarEventos() async {
    final db = await database;
    final resultado = await db.query(
      _tabelaEventos,
      orderBy: 'data ASC, horario ASC, id ASC',
    );
    return resultado.map((m) => EventoModel.fromMap(m)).toList();
  }

  /// READ - Eventos de um dia específico.
  Future<List<EventoModel>> buscarEventosPorData(DateTime data) async {
    final db = await database;
    final resultado = await db.query(
      _tabelaEventos,
      where: 'data = ?',
      whereArgs: [FormatoData.iso(data)],
      orderBy: 'horario ASC, id ASC',
    );
    return resultado.map((m) => EventoModel.fromMap(m)).toList();
  }

  /// READ - Eventos de um mês inteiro (usado para desenhar o calendário).
  Future<List<EventoModel>> buscarEventosPorMes(int ano, int mes) async {
    final inicio = DateTime(ano, mes, 1);
    final fim = DateTime(ano, mes + 1, 0); // último dia do mês
    final db = await database;
    final resultado = await db.query(
      _tabelaEventos,
      where: 'data >= ? AND data <= ?',
      whereArgs: [FormatoData.iso(inicio), FormatoData.iso(fim)],
      orderBy: 'data ASC, horario ASC, id ASC',
    );
    return resultado.map((m) => EventoModel.fromMap(m)).toList();
  }

  /// READ - Próximos eventos: de [inicio] (hoje) em diante.
  Future<List<EventoModel>> listarProximosEventos(
    DateTime inicio, {
    int limite = 50,
  }) async {
    final db = await database;
    final resultado = await db.query(
      _tabelaEventos,
      where: 'data >= ?',
      whereArgs: [FormatoData.iso(inicio)],
      orderBy: 'data ASC, horario ASC, id ASC',
      limit: limite,
    );
    return resultado.map((m) => EventoModel.fromMap(m)).toList();
  }

  /// UPDATE - Atualiza um evento existente (pelo id). Não altera "criado_em".
  Future<int> atualizarEvento(EventoModel evento) async {
    final db = await database;
    final mapa = evento.toMap()
      ..remove('id')
      ..remove('criado_em');
    return await db.update(
      _tabelaEventos,
      mapa,
      where: 'id = ?',
      whereArgs: [evento.id],
    );
  }

  /// DELETE - Exclui um evento.
  Future<int> excluirEvento(int id) async {
    final db = await database;
    return await db.delete(
      _tabelaEventos,
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}

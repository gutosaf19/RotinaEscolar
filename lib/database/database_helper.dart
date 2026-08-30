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

import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

import '../models/tarefa_model.dart';

class DatabaseHelper {
  // Construtor privado + instância estática única (Singleton).
  DatabaseHelper._construtorInterno();
  static final DatabaseHelper instance =
      DatabaseHelper._construtorInterno();

  static Database? _database;

  static const String _nomeTabela = 'tarefas';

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
      version: 1,
      onCreate: _criarTabelas,
    );
  }

  /// Executado apenas na primeira vez em que o banco é criado.
  /// Cria a tabela "tarefas" com base na Model TarefaModel.
  Future<void> _criarTabelas(Database db, int versao) async {
    await db.execute('''
      CREATE TABLE $_nomeTabela(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        titulo TEXT NOT NULL,
        materia TEXT NOT NULL,
        urgente INTEGER NOT NULL,
        dia TEXT NOT NULL
      )
    ''');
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
}

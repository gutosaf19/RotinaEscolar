// ==========================
// ARQUIVO: tarefa_model.dart
// ==========================
//
// Model responsável por representar uma Tarefa que é persistida
// no banco de dados SQLite. Diferente da classe "Tarefa" (em
// lib/modelos/tarefa.dart), que é usada apenas em memória pelas
// telas originais do app, esta Model possui um "id" (chave primária
// do SQLite) e sabe converter seus dados de/para Map, formato exigido
// pelo pacote sqflite para gravar e ler linhas da tabela.

class TarefaModel {
  final int? id; // Nulo enquanto a tarefa ainda não foi salva no banco
  final String titulo;
  final String materia;
  final bool urgente;
  final String dia;

  /// Data completa da tarefa em texto ISO ("2026-11-30"). É OPCIONAL:
  /// tarefas antigas (só com dia da semana) continuam válidas e têm
  /// data nula. Quando preenchida, a tarefa aparece no Calendário Escolar.
  final String? data;

  TarefaModel({
    this.id,
    required this.titulo,
    required this.materia,
    required this.urgente,
    required this.dia,
    this.data,
  });

  /// Converte o objeto em um Map<String, dynamic>, formato aceito
  /// pelo sqflite para operações de insert/update.
  /// Obs: valores booleanos não existem no SQLite, por isso "urgente"
  /// é armazenado como INTEGER (0 = falso, 1 = verdadeiro).
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'titulo': titulo,
      'materia': materia,
      'urgente': urgente ? 1 : 0,
      'dia': dia,
      'data': data,
    };
  }

  /// Cria uma TarefaModel a partir de um Map (linha retornada pelo
  /// banco de dados SQLite).
  factory TarefaModel.fromMap(Map<String, dynamic> map) {
    return TarefaModel(
      id: map['id'] as int?,
      titulo: map['titulo'] as String,
      materia: map['materia'] as String,
      urgente: (map['urgente'] as int) == 1,
      dia: map['dia'] as String,
      // Coluna criada na migração do banco (versão 2); pode ser nula.
      data: map['data'] as String?,
    );
  }

  /// Cria uma cópia da tarefa alterando apenas os campos informados.
  /// Muito útil na tela de edição (Update do CRUD).
  TarefaModel copyWith({
    int? id,
    String? titulo,
    String? materia,
    bool? urgente,
    String? dia,
    String? data,
    bool removerData = false,
  }) {
    return TarefaModel(
      id: id ?? this.id,
      titulo: titulo ?? this.titulo,
      materia: materia ?? this.materia,
      urgente: urgente ?? this.urgente,
      dia: dia ?? this.dia,
      data: removerData ? null : (data ?? this.data),
    );
  }
}

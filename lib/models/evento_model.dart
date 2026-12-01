// ==========================
// ARQUIVO: evento_model.dart
// ==========================
//
// Model de um Evento do Calendário Escolar (prova, trabalho, atividade...).
// Cada evento é uma linha da tabela "eventos" do SQLite (arquivo
// organizador_escolar.db). Assim como a TarefaModel, esta classe sabe
// converter seus dados de/para Map (toMap / fromMap), formato exigido
// pelo pacote sqflite.

import 'formato_data.dart';

class EventoModel {
  // Opções oferecidas no formulário (também usadas nas validações).
  /// Categoria usada para as "datas importantes" (aniversários, reuniões,
  /// datas comemorativas...). Elas ficam na MESMA tabela de eventos e são
  /// diferenciadas apenas por esta categoria.
  static const String categoriaDataImportante = 'Data importante';

  static const List<String> categorias = [
    'Prova',
    'Trabalho',
    'Atividade',
    'Estudo',
    'Compromisso',
    'Lembrete',
    'Outro',
    categoriaDataImportante,
  ];

  static const List<String> prioridades = ['Baixa', 'Média', 'Alta'];

  static const List<String> materias = [
    'Matemática',
    'Português',
    'História',
    'Geografia',
    'Química',
    'Física',
    'Biologia',
  ];

  final int? id; // Nulo enquanto o evento ainda não foi salvo no banco
  final String titulo;
  final String descricao;
  final String categoria;
  final String? materia; // Opcional ("quando aplicável")
  final DateTime data; // Somente ano/mês/dia
  final String? horario; // Opcional, formato "HH:mm"
  final String prioridade;

  /// Índice da cor escolhida pelo usuário na paleta (CoresCalendario.paleta).
  /// Nulo = usar a cor padrão da categoria.
  final int? cor;

  /// Momento em que o evento foi cadastrado (texto ISO 8601). É preenchido
  /// automaticamente pelo DatabaseHelper ao inserir.
  final String? criadoEm;

  const EventoModel({
    this.id,
    required this.titulo,
    this.descricao = '',
    required this.categoria,
    this.materia,
    required this.data,
    this.horario,
    this.prioridade = 'Média',
    this.cor,
    this.criadoEm,
  });

  /// Converte o evento em Map para gravar no SQLite.
  /// A data é salva em texto ISO ("2026-11-30"), que ordena corretamente.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'titulo': titulo,
      'descricao': descricao,
      'categoria': categoria,
      'materia': materia,
      'data': FormatoData.iso(data),
      'horario': horario,
      'prioridade': prioridade,
      'cor': cor,
      'criado_em': criadoEm,
    };
  }

  /// Cria um EventoModel a partir de uma linha do banco.
  factory EventoModel.fromMap(Map<String, dynamic> map) {
    return EventoModel(
      id: map['id'] as int?,
      titulo: map['titulo'] as String,
      descricao: (map['descricao'] as String?) ?? '',
      categoria: map['categoria'] as String,
      materia: map['materia'] as String?,
      data: FormatoData.parse(map['data'] as String),
      horario: map['horario'] as String?,
      prioridade: (map['prioridade'] as String?) ?? 'Média',
      cor: map['cor'] as int?,
      criadoEm: map['criado_em'] as String?,
    );
  }
}

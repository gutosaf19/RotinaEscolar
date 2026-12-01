// ==========================
// ARQUIVO: item_calendario.dart
// ==========================
//
// O calendário mostra quatro tipos de coisas que vêm de fontes diferentes:
//   - Evento            (SQLite, tabela "eventos")
//   - Tarefa com data   (SQLite, tabela "tarefas")
//   - Data importante   (SQLite, tabela "datas_importantes")
//   - Feriado nacional  (BrasilAPI)
//
// Para que o calendário, a lista do dia, a lista de próximos compromissos
// e a tela inicial tratem tudo da mesma forma, cada fonte é convertida em
// um [ItemCalendario] (título, data, cor, rótulo, ícone...). A cor e as
// marcações vêm SEMPRE dos dados reais (categoria, prioridade, cor escolhida).

import 'package:flutter/material.dart';

import 'evento_model.dart';
import 'feriado_model.dart';
import 'tarefa_model.dart';

/// Cores padrão do calendário e a paleta para personalização.
class CoresCalendario {
  static const MaterialColor tarefa = Colors.blue; // tarefas e atividades
  static const MaterialColor prova = Colors.red; // provas e avaliações
  static const MaterialColor trabalho = Colors.purple; // trabalhos e entregas
  static const MaterialColor feriado = Colors.green; // feriados
  static const MaterialColor compromisso = Colors.orange; // compromissos
  static const MaterialColor lembrete = Colors.amber; // lembretes e datas importantes
  static const MaterialColor outro = Colors.blueGrey; // categoria "Outro"

  /// Paleta que o usuário pode escolher. O que fica salvo no SQLite é o
  /// ÍNDICE da cor nesta lista (por isso a ordem não deve mudar).
  static const List<MaterialColor> paleta = [
    Colors.blue,
    Colors.red,
    Colors.purple,
    Colors.green,
    Colors.orange,
    Colors.amber,
    Colors.pink,
    Colors.teal,
    Colors.brown,
    Colors.blueGrey,
  ];

  static const List<String> nomesPaleta = [
    'Azul', 'Vermelho', 'Roxo', 'Verde', 'Laranja',
    'Amarelo', 'Rosa', 'Verde-água', 'Marrom', 'Cinza',
  ];

  /// Cor correspondente a um índice salvo (nulo/inválido = [padrao]).
  static MaterialColor daPaleta(int? indice, MaterialColor padrao) {
    if (indice == null || indice < 0 || indice >= paleta.length) return padrao;
    return paleta[indice];
  }

  /// Cor padrão de cada categoria de evento.
  static MaterialColor porCategoria(String categoria) {
    switch (categoria) {
      case 'Prova':
        return prova;
      case 'Trabalho':
        return trabalho;
      case 'Atividade':
      case 'Estudo':
        return tarefa;
      case 'Compromisso':
        return compromisso;
      case 'Lembrete':
      case EventoModel.categoriaDataImportante:
        return lembrete;
      default:
        return outro; // "Outro"
    }
  }

  /// Ícone de cada categoria de evento.
  static IconData iconeCategoria(String categoria) {
    switch (categoria) {
      case 'Prova':
        return Icons.quiz;
      case 'Trabalho':
        return Icons.assignment_turned_in;
      case 'Atividade':
        return Icons.edit_note;
      case 'Estudo':
        return Icons.menu_book;
      case 'Compromisso':
        return Icons.event;
      case 'Lembrete':
        return Icons.notifications_active;
      case EventoModel.categoriaDataImportante:
        return Icons.star;
      default:
        return Icons.push_pin;
    }
  }
}

enum TipoItem { evento, tarefa, feriado }

/// Grupos usados na prévia da tela inicial.
enum GrupoItem { prova, trabalho, feriado, evento }

class ItemCalendario {
  final TipoItem tipo;
  final GrupoItem grupo;
  final String titulo;
  final DateTime data;
  final String? horario;

  /// Texto que descreve o tipo: "Prova", "Tarefa", "Feriado nacional"...
  final String rotulo;
  final MaterialColor cor;
  final IconData icone;

  /// Dia "importante" (prova, trabalho, prioridade alta, data marcada):
  /// ganha destaque (borda/fundo) no calendário.
  final bool importante;

  /// Prioridade alta: ganha uma bandeirinha no dia.
  final bool prioridadeAlta;

  /// Objeto original: EventoModel, TarefaModel ou Feriado.
  final Object origem;

  const ItemCalendario({
    required this.tipo,
    required this.grupo,
    required this.titulo,
    required this.data,
    required this.rotulo,
    required this.cor,
    required this.icone,
    required this.origem,
    this.horario,
    this.importante = false,
    this.prioridadeAlta = false,
  });

  // ---------- Conversões a partir de cada fonte de dados ----------

  factory ItemCalendario.deEvento(EventoModel e) {
    final padrao = CoresCalendario.porCategoria(e.categoria);
    return ItemCalendario(
      tipo: TipoItem.evento,
      grupo: e.categoria == 'Prova'
          ? GrupoItem.prova
          : (e.categoria == 'Trabalho' ? GrupoItem.trabalho : GrupoItem.evento),
      titulo: e.titulo,
      data: e.data,
      horario: e.horario,
      rotulo: e.categoria,
      cor: CoresCalendario.daPaleta(e.cor, padrao),
      icone: CoresCalendario.iconeCategoria(e.categoria),
      importante: e.categoria == 'Prova' ||
          e.categoria == 'Trabalho' ||
          e.categoria == EventoModel.categoriaDataImportante ||
          e.prioridade == 'Alta',
      prioridadeAlta: e.prioridade == 'Alta',
      origem: e,
    );
  }

  /// Converte uma tarefa SQLite que possui data. (Quem chama garante que
  /// [t.data] é válida; veja AgendaService.)
  factory ItemCalendario.deTarefa(TarefaModel t, DateTime data) {
    return ItemCalendario(
      tipo: TipoItem.tarefa,
      grupo: GrupoItem.evento,
      titulo: t.titulo,
      data: data,
      rotulo: t.urgente ? 'Tarefa urgente' : 'Tarefa',
      cor: CoresCalendario.tarefa,
      icone: Icons.task_alt,
      importante: t.urgente,
      prioridadeAlta: t.urgente,
      origem: t,
    );
  }

  factory ItemCalendario.deFeriado(Feriado f) {
    return ItemCalendario(
      tipo: TipoItem.feriado,
      grupo: GrupoItem.feriado,
      titulo: f.nome,
      data: f.data,
      rotulo: 'Feriado ${f.tipoFormatado.toLowerCase()}',
      cor: CoresCalendario.feriado,
      icone: Icons.celebration,
      origem: f,
    );
  }

  /// Dias entre [hoje] e a data do item (0 = hoje, negativo = passou).
  /// Usa UTC para contar apenas dias completos.
  int diasAte(DateTime hoje) {
    final alvo = DateTime.utc(data.year, data.month, data.day);
    final ref = DateTime.utc(hoje.year, hoje.month, hoje.day);
    return alvo.difference(ref).inDays;
  }

  /// "14:30 • Prova" etc. Usado como subtítulo nas listas.
  String get descricaoCurta {
    final partes = <String>[rotulo];
    if (horario != null && horario!.isNotEmpty) partes.add(horario!);
    if (prioridadeAlta && tipo == TipoItem.evento) partes.add('Prioridade alta');
    return partes.join(' • ');
  }

  /// Ordem de exibição dentro de um mesmo dia: feriados primeiro,
  /// depois eventos/tarefas por horário.
  static int comparar(ItemCalendario a, ItemCalendario b) {
    int peso(TipoItem t) => t == TipoItem.feriado ? 0 : 1;

    final porData = a.data.compareTo(b.data);
    if (porData != 0) return porData;
    final porTipo = peso(a.tipo).compareTo(peso(b.tipo));
    if (porTipo != 0) return porTipo;
    final porHora = (a.horario ?? '').compareTo(b.horario ?? '');
    if (porHora != 0) return porHora;
    return a.titulo.compareTo(b.titulo);
  }
}


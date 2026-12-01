// ==========================
// ARQUIVO: formato_data.dart
// ==========================
//
// Funções utilitárias para trabalhar com datas no aplicativo:
//   - converter DateTime <-> texto ISO ("2026-11-30"), que é o formato
//     gravado no SQLite (permite ordenar/filtrar datas como texto);
//   - formatar datas no padrão brasileiro (DD/MM/AAAA);
//   - nomes de dias da semana e meses em português.
//
// Ficam todas aqui para não repetir código nas várias telas.

class FormatoData {
  static const List<String> _meses = [
    'janeiro', 'fevereiro', 'março', 'abril', 'maio', 'junho',
    'julho', 'agosto', 'setembro', 'outubro', 'novembro', 'dezembro',
  ];

  // DateTime.weekday: 1 = segunda ... 7 = domingo.
  static const List<String> _diasSemana = [
    'Segunda', 'Terça', 'Quarta', 'Quinta', 'Sexta', 'Sábado', 'Domingo',
  ];

  static String _dois(int n) => n.toString().padLeft(2, '0');

  /// Remove o horário: devolve apenas ano/mês/dia (meia-noite local).
  static DateTime somenteData(DateTime d) => DateTime(d.year, d.month, d.day);

  /// Data no formato ISO 8601 (somente data): "2026-11-30".
  static String iso(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${_dois(d.month)}-${_dois(d.day)}';

  /// Converte "2026-11-30" (ou um ISO completo, usando só os 10 primeiros
  /// caracteres) em DateTime. Lança [FormatException] se for inválido.
  static DateTime parse(String texto) {
    final base = texto.length >= 10 ? texto.substring(0, 10) : texto;
    final partes = base.split('-');
    if (partes.length != 3) {
      throw FormatException('Data inválida: $texto');
    }
    final ano = int.tryParse(partes[0]);
    final mes = int.tryParse(partes[1]);
    final dia = int.tryParse(partes[2]);
    if (ano == null || mes == null || dia == null) {
      throw FormatException('Data inválida: $texto');
    }
    return DateTime(ano, mes, dia);
  }

  /// Versão de [parse] que devolve null em vez de lançar exceção.
  static DateTime? tentarParse(String? texto) {
    if (texto == null || texto.isEmpty) return null;
    try {
      return parse(texto);
    } on FormatException {
      return null;
    }
  }

  /// Padrão brasileiro: 30/11/2026.
  static String dataBR(DateTime d) =>
      '${_dois(d.day)}/${_dois(d.month)}/${d.year}';

  /// Nome do dia da semana: "Segunda", "Terça"... (mesmos nomes usados no
  /// cadastro de tarefas SQLite).
  static String diaSemana(DateTime d) => _diasSemana[d.weekday - 1];

  /// "Segunda-feira", "Sábado", "Domingo"...
  static String diaSemanaCompleto(DateTime d) {
    final nome = _diasSemana[d.weekday - 1];
    return d.weekday <= 5 ? '$nome-feira' : nome;
  }

  /// "Segunda-feira, 30 de novembro de 2026".
  static String dataLonga(DateTime d) =>
      '${diaSemanaCompleto(d)}, ${d.day} de ${_meses[d.month - 1]} de ${d.year}';

  /// "Novembro de 2026" (título do calendário).
  static String mesAno(DateTime d) {
    final mes = _meses[d.month - 1];
    return '${mes[0].toUpperCase()}${mes.substring(1)} de ${d.year}';
  }

  /// Texto de contagem regressiva: "Hoje", "Amanhã", "Em 5 dias".
  static String textoDias(int dias) {
    if (dias == 0) return 'Hoje';
    if (dias == 1) return 'Amanhã';
    return 'Em $dias dias';
  }
}

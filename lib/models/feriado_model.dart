// ==========================
// ARQUIVO: feriado_model.dart
// ==========================
//
// Model responsável por representar um Feriado Nacional retornado pela
// BrasilAPI (https://brasilapi.com.br/api/feriados/v1/{ano}).
//
// Exemplo de um item do JSON devolvido pela API:
//
//   {
//     "date": "2026-04-21",
//     "name": "Tiradentes",
//     "type": "national"
//   }
//
// Assim como a TarefaModel (SQLite) sabe converter Map <-> objeto, esta
// classe sabe converter o JSON da API em um objeto Dart (fromJson).

class Feriado {
  /// Data do feriado (apenas ano/mês/dia, sem horário).
  final DateTime data;

  /// Nome do feriado (ex.: "Tiradentes").
  final String nome;

  /// Tipo informado pela API (ex.: "national").
  final String tipo;

  const Feriado({
    required this.data,
    required this.nome,
    required this.tipo,
  });

  /// Converte um item do JSON (já decodificado como Map) em [Feriado].
  ///
  /// Lança [FormatException] caso o item não tenha o formato esperado
  /// (campos ausentes, tipos errados ou data inválida). Quem chama
  /// (FeriadosService) trata essa exceção e mostra uma mensagem amigável.
  factory Feriado.fromJson(Map<String, dynamic> json) {
    final dataTexto = json['date'];
    final nome = json['name'];

    // Validação: "date" e "name" são obrigatórios e devem ser textos.
    if (dataTexto is! String || nome is! String || nome.trim().isEmpty) {
      throw const FormatException('Item de feriado com campos inválidos.');
    }

    // A API devolve a data no formato "yyyy-MM-dd". Separamos as partes
    // manualmente para criar um DateTime "puro" (meia-noite local), sem
    // problemas de fuso horário.
    final partes = dataTexto.split('-');
    if (partes.length != 3) {
      throw FormatException('Data em formato inesperado: $dataTexto');
    }

    final ano = int.tryParse(partes[0]);
    final mes = int.tryParse(partes[1]);
    final dia = int.tryParse(partes[2]);

    if (ano == null || mes == null || dia == null) {
      throw FormatException('Data em formato inesperado: $dataTexto');
    }

    return Feriado(
      data: DateTime(ano, mes, dia),
      nome: nome.trim(),
      // "type" é opcional: se não vier, assumimos "national".
      tipo: (json['type'] as String?) ?? 'national',
    );
  }

  /// Tipo traduzido para exibição (a API devolve "national").
  String get tipoFormatado {
    if (tipo == 'national') return 'Nacional';
    if (tipo.isEmpty) return 'Nacional';
    return tipo[0].toUpperCase() + tipo.substring(1);
  }

  /// Quantidade de dias entre [hoje] e o feriado.
  /// 0 = é hoje, 1 = amanhã, negativo = já passou.
  ///
  /// Usamos DateTime.utc para que a diferença conte apenas dias
  /// completos (evita erros por causa de horário de verão).
  int diasAte(DateTime hoje) {
    final dataFeriado = DateTime.utc(data.year, data.month, data.day);
    final dataHoje = DateTime.utc(hoje.year, hoje.month, hoje.day);
    return dataFeriado.difference(dataHoje).inDays;
  }
}

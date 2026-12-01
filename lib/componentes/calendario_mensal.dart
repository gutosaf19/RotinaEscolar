// ==========================
// ARQUIVO: calendario_mensal.dart
// ==========================
//
// Widgets visuais do calendário:
//   - CalendarioMensal: grade do mês, com semanas, dia atual, dia
//     selecionado, pontinhos coloridos e destaque de dias importantes;
//   - LegendaCalendario: explica o significado das cores e marcações.
//
// Eles NÃO buscam dados: recebem do pai (TelaCalendario) os itens de cada
// dia (eventos, tarefas, datas importantes e feriados reais, vindos do
// SQLite e da BrasilAPI). Toda cor e marcação é calculada a partir desses
// itens; nada é decorativo ou fixo.

import 'package:flutter/material.dart';

import '../models/formato_data.dart';
import '../models/item_calendario.dart';

class CalendarioMensal extends StatelessWidget {
  /// Mês exibido (apenas ano e mês importam; o dia é ignorado).
  final DateTime mes;

  /// Itens de cada dia do mês, indexados pelo número do dia (1 a 31).
  final Map<int, List<ItemCalendario>> itensPorDia;

  /// Data atual, para marcar o "hoje".
  final DateTime hoje;

  /// Dia selecionado pelo usuário.
  final DateTime? selecionado;

  final ValueChanged<DateTime> aoSelecionarDia;
  final VoidCallback aoMesAnterior;
  final VoidCallback aoProximoMes;
  final VoidCallback aoVoltarHoje;

  const CalendarioMensal({
    super.key,
    required this.mes,
    required this.itensPorDia,
    required this.hoje,
    required this.selecionado,
    required this.aoSelecionarDia,
    required this.aoMesAnterior,
    required this.aoProximoMes,
    required this.aoVoltarHoje,
  });

  // Semana começando no domingo (padrão dos calendários brasileiros).
  static const List<String> _diasSemana = ['D', 'S', 'T', 'Q', 'Q', 'S', 'S'];

  // Máximo de pontinhos por dia (os demais viram um "+").
  static const int _maxPontos = 4;

  bool _mesmoDia(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    // O "dia 0" do mês seguinte é o último dia do mês atual.
    final totalDias = DateTime(mes.year, mes.month + 1, 0).day;

    // DateTime.weekday: segunda = 1 ... domingo = 7. Com "% 7" o domingo
    // vira 0, que é o número de células vazias antes do dia 1.
    final celulasVazias = DateTime(mes.year, mes.month, 1).weekday % 7;

    final celulas = <Widget>[
      for (var i = 0; i < celulasVazias; i++) const SizedBox.shrink(),
      for (var dia = 1; dia <= totalDias; dia++) _construirDia(dia),
    ];

    return Column(
      children: [
        // Cabeçalho: setas para navegar entre os meses.
        Row(
          children: [
            IconButton(
              tooltip: 'Mês anterior',
              icon: const Icon(Icons.chevron_left),
              onPressed: aoMesAnterior,
            ),
            Expanded(
              child: Text(
                FormatoData.mesAno(mes),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Próximo mês',
              icon: const Icon(Icons.chevron_right),
              onPressed: aoProximoMes,
            ),
          ],
        ),
        const SizedBox(height: 8),

        // Linha com as iniciais dos dias da semana.
        Row(
          children: _diasSemana
              .map(
                (d) => Expanded(
                  child: Center(
                    child: Text(
                      d,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.indigo.shade400,
                      ),
                    ),
                  ),
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 4),

        // Grade com 7 colunas: cada linha é uma semana. A proporção < 1
        // deixa as células mais altas, com espaço para os pontinhos.
        // AnimatedSwitcher: ao trocar de mês, a grade antiga some e a nova
        // aparece com um fade discreto (a "key" muda a cada mês).
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: GridView.count(
            key: ValueKey('${mes.year}-${mes.month}'),
            crossAxisCount: 7,
            childAspectRatio: 0.8,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: celulas,
          ),
        ),
        const SizedBox(height: 4),

        TextButton.icon(
          onPressed: aoVoltarHoje,
          icon: const Icon(Icons.today, size: 18),
          label: const Text('Ir para hoje'),
        ),
      ],
    );
  }

  /// Constrói a célula de um dia a partir dos itens reais daquela data.
  Widget _construirDia(int dia) {
    final data = DateTime(mes.year, mes.month, dia);
    final itens = itensPorDia[dia] ?? const <ItemCalendario>[];

    final ehHoje = _mesmoDia(data, hoje);
    final ehSelecionado = selecionado != null && _mesmoDia(data, selecionado!);

    // Dia "importante": tem prova, trabalho, prioridade alta ou data
    // marcada pelo usuário. A cor do destaque é a do primeiro item assim.
    MaterialColor? corDestaque;
    for (final item in itens) {
      if (item.importante) {
        corDestaque = item.cor;
        break;
      }
    }
    final temPrioridadeAlta = itens.any((i) => i.prioridadeAlta);

    // Fundo: selecionado (índigo) > importante (tom suave da cor).
    Color? fundo;
    if (ehSelecionado) {
      fundo = Colors.indigo;
    } else if (corDestaque != null) {
      fundo = corDestaque.shade50;
    }

    // Borda: hoje (anel índigo grosso) > importante (borda na cor).
    Border? borda;
    if (ehHoje) {
      borda = Border.all(
        color: ehSelecionado ? Colors.white : Colors.indigo,
        width: 2.2,
      );
    } else if (corDestaque != null && !ehSelecionado) {
      borda = Border.all(color: corDestaque.shade400, width: 1.5);
    }

    // Cor do número: dias sem compromisso ficam em cinza discreto.
    Color corNumero = itens.isEmpty ? Colors.grey.shade700 : Colors.black87;
    if (ehSelecionado) corNumero = Colors.white;

    return Padding(
      padding: const EdgeInsets.all(2),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => aoSelecionarDia(data),
        // AnimatedContainer: a seleção/destaque do dia muda suavemente.
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          decoration: BoxDecoration(
            color: fundo,
            borderRadius: BorderRadius.circular(12),
            border: borda,
          ),
          child: Stack(
            children: [
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '$dia',
                      style: TextStyle(
                        color: corNumero,
                        fontWeight: (ehHoje || ehSelecionado || itens.isNotEmpty)
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
                    const SizedBox(height: 2),
                    _construirPontos(itens, ehSelecionado),
                  ],
                ),
              ),
              // Bandeirinha: há compromisso de prioridade alta neste dia.
              if (temPrioridadeAlta)
                Positioned(
                  top: 2,
                  right: 3,
                  child: Icon(
                    Icons.flag,
                    size: 11,
                    color: ehSelecionado ? Colors.white : Colors.red.shade700,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// Pontinhos coloridos (um por compromisso), respeitando o espaço.
  Widget _construirPontos(List<ItemCalendario> itens, bool selecionado) {
    if (itens.isEmpty) {
      // Reserva a altura para os dias não "pularem" de tamanho.
      return const SizedBox(height: 7);
    }

    final excedeu = itens.length > _maxPontos;
    final visiveis = excedeu ? _maxPontos - 1 : itens.length;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < visiveis; i++)
          Container(
            width: 7,
            height: 7,
            margin: const EdgeInsets.symmetric(horizontal: 1),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: itens[i].cor.shade600,
              // Contorno branco para os pontos aparecerem no dia selecionado.
              border: selecionado
                  ? Border.all(color: Colors.white, width: 1)
                  : null,
            ),
          ),
        if (excedeu)
          Text(
            '+',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: selecionado ? Colors.white : Colors.black54,
              height: 0.9,
            ),
          ),
      ],
    );
  }
}

/// Legenda visual: explica o significado de cada cor e marcação.
class LegendaCalendario extends StatelessWidget {
  const LegendaCalendario({super.key});

  Widget _ponto(Color cor) => Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(color: cor, shape: BoxShape.circle),
      );

  Widget _item(Widget marcador, String texto) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        marcador,
        const SizedBox(width: 6),
        Text(texto, style: const TextStyle(fontSize: 12.5)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 14,
      runSpacing: 6,
      children: [
        _item(_ponto(CoresCalendario.tarefa.shade600), 'Tarefas e atividades'),
        _item(_ponto(CoresCalendario.prova.shade600), 'Provas e avaliações'),
        _item(_ponto(CoresCalendario.trabalho.shade600), 'Trabalhos e entregas'),
        _item(_ponto(CoresCalendario.feriado.shade600), 'Feriados nacionais'),
        _item(_ponto(CoresCalendario.compromisso.shade600), 'Compromissos'),
        _item(
          _ponto(CoresCalendario.lembrete.shade600),
          'Lembretes e datas importantes',
        ),
        _item(_ponto(CoresCalendario.outro.shade600), 'Outros'),
        _item(_ponto(Colors.grey.shade400), 'Dia sem compromissos'),
        _item(
          Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(5),
              border: Border.all(color: Colors.indigo, width: 2),
            ),
          ),
          'Hoje',
        ),
        _item(
          Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(
              color: Colors.red.shade50,
              borderRadius: BorderRadius.circular(5),
              border: Border.all(color: Colors.red.shade400, width: 1.5),
            ),
          ),
          'Dia importante',
        ),
        _item(
          Icon(Icons.flag, size: 14, color: Colors.red.shade700),
          'Prioridade alta',
        ),
        _item(
          const Icon(Icons.palette, size: 14, color: Colors.black54),
          'Cor escolhida por você',
        ),
      ],
    );
  }
}

// Testes de widget do Calendário Escolar.
// Execute com: flutter test

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:trabalho01_app/componentes/calendario_mensal.dart';
import 'package:trabalho01_app/models/feriado_model.dart';
import 'package:trabalho01_app/models/item_calendario.dart';

Widget _montar({
  required Map<int, List<ItemCalendario>> itens,
  required ValueChanged<DateTime> aoSelecionar,
}) {
  return MaterialApp(
    home: Scaffold(
      body: SingleChildScrollView(
        child: CalendarioMensal(
          mes: DateTime(2026, 12),
          hoje: DateTime(2026, 12, 10),
          selecionado: null,
          itensPorDia: itens,
          aoSelecionarDia: aoSelecionar,
          aoMesAnterior: () {},
          aoProximoMes: () {},
          aoVoltarHoje: () {},
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('mostra o mês, todos os dias e permite selecionar um dia',
      (tester) async {
    DateTime? tocado;
    await tester.pumpWidget(_montar(itens: {}, aoSelecionar: (d) => tocado = d));

    expect(find.text('Dezembro de 2026'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    expect(find.text('31'), findsOneWidget);

    await tester.tap(find.text('25'));
    expect(tocado, DateTime(2026, 12, 25));
  });

  testWidgets('dia com feriado continua selecionável e exibe marcação',
      (tester) async {
    final natal = ItemCalendario.deFeriado(
      Feriado(data: DateTime(2026, 12, 25), nome: 'Natal', tipo: 'national'),
    );
    DateTime? tocado;
    await tester.pumpWidget(
      _montar(itens: {25: [natal]}, aoSelecionar: (d) => tocado = d),
    );

    await tester.tap(find.text('25'));
    expect(tocado, DateTime(2026, 12, 25));
    expect(natal.cor, CoresCalendario.feriado);
  });

  testWidgets('legenda explica as cores', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: LegendaCalendario())),
    );
    expect(find.text('Provas e avaliações'), findsOneWidget);
    expect(find.text('Feriados nacionais'), findsOneWidget);
  });
}

// Testes de unidade: datas, modelos do SQLite e serviço da BrasilAPI.
// Execute com: flutter test

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:trabalho01_app/models/evento_model.dart';
import 'package:trabalho01_app/models/feriado_model.dart';
import 'package:trabalho01_app/models/formato_data.dart';
import 'package:trabalho01_app/models/item_calendario.dart';
import 'package:trabalho01_app/models/tarefa_model.dart';
import 'package:trabalho01_app/services/feriados_service.dart';

http.Response _json(String corpo, [int status = 200]) =>
    http.Response.bytes(utf8.encode(corpo), status);

void main() {
  group('FormatoData', () {
    test('ISO, parse e formato brasileiro', () {
      final d = DateTime(2026, 11, 30);
      expect(FormatoData.iso(d), '2026-11-30');
      expect(FormatoData.parse('2026-12-25'), DateTime(2026, 12, 25));
      expect(FormatoData.dataBR(d), '30/11/2026');
      expect(FormatoData.tentarParse('abc'), isNull);
    });

    test('nomes em português', () {
      final d = DateTime(2026, 11, 30);
      expect(FormatoData.diaSemana(d), 'Segunda');
      expect(FormatoData.mesAno(d), 'Novembro de 2026');
      expect(FormatoData.textoDias(0), 'Hoje');
      expect(FormatoData.textoDias(1), 'Amanhã');
      expect(FormatoData.textoDias(5), 'Em 5 dias');
    });
  });

  group('Modelos (SQLite)', () {
    test('EventoModel: ida e volta pelo Map', () {
      final evento = EventoModel(
        id: 7,
        titulo: 'Prova de Física',
        categoria: 'Prova',
        materia: 'Física',
        data: DateTime(2026, 12, 3),
        horario: '08:00',
        prioridade: 'Alta',
        cor: 2,
      );
      final mapa = evento.toMap();
      expect(mapa['data'], '2026-12-03');

      final lido = EventoModel.fromMap(mapa);
      expect(lido.titulo, 'Prova de Física');
      expect(lido.data, DateTime(2026, 12, 3));
      expect(lido.cor, 2);
    });

    test('categorias incluem Lembrete e Data importante', () {
      expect(EventoModel.categorias, contains('Lembrete'));
      expect(EventoModel.categorias, contains(EventoModel.categoriaDataImportante));
    });

    test('criado_em é lido do banco e cores seguem a categoria', () {
      final lido = EventoModel.fromMap({
        'id': 1,
        'titulo': 'Aniversário da Ana',
        'descricao': null,
        'categoria': EventoModel.categoriaDataImportante,
        'materia': null,
        'data': '2026-12-10',
        'horario': null,
        'prioridade': null,
        'cor': null,
        'criado_em': '2026-11-30T10:00:00.000',
      });
      expect(lido.criadoEm, '2026-11-30T10:00:00.000');
      expect(lido.prioridade, 'Média');

      expect(CoresCalendario.porCategoria('Prova'), CoresCalendario.prova);
      expect(CoresCalendario.porCategoria('Trabalho'), CoresCalendario.trabalho);
      expect(CoresCalendario.porCategoria('Atividade'), CoresCalendario.tarefa);
      expect(CoresCalendario.porCategoria('Compromisso'),
          CoresCalendario.compromisso);
      expect(CoresCalendario.porCategoria('Lembrete'), CoresCalendario.lembrete);
      // Cor escolhida pelo usuário sobrescreve a cor da categoria.
      expect(ItemCalendario.deEvento(lido).cor, CoresCalendario.lembrete);
      expect(CoresCalendario.daPaleta(2, CoresCalendario.prova),
          CoresCalendario.trabalho);
    });

    test('TarefaModel antiga (sem data) continua válida', () {
      final antiga = TarefaModel.fromMap({
        'id': 1,
        'titulo': 'Resumo',
        'materia': 'História',
        'urgente': 0,
        'dia': 'Quarta',
      });
      expect(antiga.data, isNull);
      expect(antiga.copyWith(data: '2026-12-05').data, '2026-12-05');
    });
  });

  group('FeriadosService (BrasilAPI simulada)', () {
    test('converte o JSON e ordena por data', () async {
      final service = FeriadosService(
        client: MockClient((req) async {
          expect(req.url.toString(),
              'https://brasilapi.com.br/api/feriados/v1/2026');
          return _json('[{"date":"2026-11-15","name":"Proclamação da República","type":"national"},'
              '{"date":"2026-01-01","name":"Confraternização mundial","type":"national"}]');
        }),
      );
      final lista = await service.buscarFeriados(2026);
      expect(lista.map((Feriado f) => f.nome).toList(),
          ['Confraternização mundial', 'Proclamação da República']);
    });

    test('lista vazia, erro HTTP e falta de internet viram mensagem amigável',
        () async {
      expect(
        FeriadosService(client: MockClient((_) async => _json('[]')))
            .buscarFeriados(2026),
        throwsA(isA<FeriadosException>()),
      );
      expect(
        FeriadosService(client: MockClient((_) async => _json('{}', 500)))
            .buscarFeriados(2026),
        throwsA(isA<FeriadosException>()),
      );
      expect(
        FeriadosService(
          client: MockClient((_) async => throw http.ClientException('sem rede')),
        ).buscarFeriados(2026),
        throwsA(isA<FeriadosException>()),
      );
    });
  });
}

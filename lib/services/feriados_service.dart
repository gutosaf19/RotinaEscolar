// ==========================
// ARQUIVO: feriados_service.dart
// ==========================
//
// Serviço responsável por consultar a BrasilAPI (feriados nacionais).
// Toda a lógica de rede fica aqui, deixando a tela (TelaFeriadosNacionais)
// responsável apenas por exibir os dados.
//
// Endpoint utilizado (método GET, sem autenticação/token):
//   https://brasilapi.com.br/api/feriados/v1/{ano}
//
// Fluxo da requisição:
//   1. Monta a URL com o ano informado.
//   2. Envia o GET com o pacote `http` (await, pois é assíncrono).
//   3. Confere o status HTTP (200 = sucesso).
//   4. Decodifica o corpo (String JSON) com jsonDecode.
//   5. Converte cada item em um objeto Feriado (Feriado.fromJson).
//   6. Ordena por data e devolve a lista.

import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/feriado_model.dart';

/// Exceção própria do serviço, com uma mensagem já pronta para ser
/// mostrada ao usuário (sem termos técnicos).
class FeriadosException implements Exception {
  final String mensagem;

  const FeriadosException(this.mensagem);

  @override
  String toString() => mensagem;
}

class FeriadosService {
  // Endereço base da API de feriados nacionais.
  static const String _urlBase = 'https://brasilapi.com.br/api/feriados/v1';

  // Tempo máximo de espera pela resposta do servidor.
  static const Duration _tempoLimite = Duration(seconds: 15);

  // Cliente HTTP. Pode ser substituído (útil em testes automatizados).
  final http.Client _client;

  FeriadosService({http.Client? client}) : _client = client ?? http.Client();

  /// Busca os feriados nacionais do [ano] informado.
  ///
  /// Retorna a lista ordenada cronologicamente. Em caso de problema,
  /// lança [FeriadosException] com uma mensagem amigável.
  Future<List<Feriado>> buscarFeriados(int ano) async {
    // Uri.parse transforma o texto em um objeto Uri válido.
    final uri = Uri.parse('$_urlBase/$ano');

    try {
      // GET assíncrono: o "await" pausa esta função até a resposta chegar,
      // sem travar a interface. O timeout evita esperar para sempre.
      final resposta = await _client.get(uri).timeout(_tempoLimite);

      // Qualquer status diferente de 200 é tratado como erro do servidor.
      if (resposta.statusCode != 200) {
        throw FeriadosException(
          'O serviço de feriados está indisponível no momento '
          '(código ${resposta.statusCode}). Tente novamente mais tarde.',
        );
      }

      // utf8.decode(bodyBytes) garante que acentos (ex.: "Proclamação")
      // sejam lidos corretamente, independente do cabeçalho da resposta.
      final corpo = utf8.decode(resposta.bodyBytes);

      // jsonDecode transforma o texto JSON em estruturas Dart
      // (List, Map, String...).
      final dados = jsonDecode(corpo);

      // O esperado é uma lista de feriados. Qualquer outra coisa
      // (ex.: um objeto de erro) é considerada resposta inesperada.
      if (dados is! List) {
        throw const FeriadosException(
          'A resposta do servidor veio em um formato inesperado.',
        );
      }

      // Resposta vazia: a requisição funcionou, mas não há feriados.
      if (dados.isEmpty) {
        throw FeriadosException(
          'Nenhum feriado foi encontrado para o ano $ano.',
        );
      }

      // Converte cada item do JSON em um objeto Feriado.
      final feriados = dados
          .map((item) => Feriado.fromJson(item as Map<String, dynamic>))
          .toList();

      // Ordenação cronológica (do mais antigo para o mais novo).
      feriados.sort((a, b) => a.data.compareTo(b.data));

      return feriados;
    } on FeriadosException {
      // Já é uma mensagem amigável: apenas repassa.
      rethrow;
    } on TimeoutException {
      throw const FeriadosException(
        'O servidor demorou demais para responder. '
        'Verifique sua conexão e tente novamente.',
      );
    } on http.ClientException {
      // Erros de rede (sem internet, DNS, conexão recusada...).
      throw const FeriadosException(
        'Não foi possível conectar à internet. '
        'Verifique sua conexão e tente novamente.',
      );
    } on FormatException {
      // JSON inválido ou item com campos errados.
      throw const FeriadosException(
        'Recebemos dados inválidos do servidor. Tente novamente mais tarde.',
      );
    } on TypeError {
      // Item do JSON que não era um objeto (cast falhou).
      throw const FeriadosException(
        'Recebemos dados inválidos do servidor. Tente novamente mais tarde.',
      );
    }
  }

  /// Libera os recursos do cliente HTTP.
  void dispose() => _client.close();
}

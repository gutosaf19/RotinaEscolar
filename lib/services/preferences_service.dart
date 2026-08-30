// ==========================
// ARQUIVO: preferences_service.dart
// ==========================
//
// Serviço responsável por salvar e recuperar informações persistentes
// simples utilizando o pacote `shared_preferences`. Diferente do SQLite
// (usado para dados estruturados, como a lista de tarefas), o
// SharedPreferences é ideal para pequenas configurações/preferências
// do usuário que precisam sobreviver ao fechamento do app.
//
// Informações persistidas:
// - Nome do usuário
// - Quantidade de acessos ao aplicativo
// - Preferência de tema (claro/escuro)
// - Se é a primeira execução do aplicativo

import 'package:shared_preferences/shared_preferences.dart';

class PreferencesService {
  // Chaves utilizadas para gravar/ler os valores no SharedPreferences.
  static const String _chaveNomeUsuario = 'nome_usuario';
  static const String _chaveContadorAcessos = 'contador_acessos';
  static const String _chaveTemaEscuro = 'tema_escuro';
  static const String _chavePrimeiraExecucao = 'primeira_execucao';

  /// Salva o nome do usuário informado.
  Future<void> salvarNomeUsuario(String nome) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_chaveNomeUsuario, nome);
  }

  /// Recupera o nome do usuário salvo (ou string vazia se nunca salvo).
  Future<String> obterNomeUsuario() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_chaveNomeUsuario) ?? '';
  }

  /// Incrementa em 1 o contador de acessos e retorna o novo valor.
  /// Chamado automaticamente pela SplashScreen a cada abertura do app.
  Future<int> incrementarContadorAcessos() async {
    final prefs = await SharedPreferences.getInstance();
    final atual = prefs.getInt(_chaveContadorAcessos) ?? 0;
    final novoValor = atual + 1;
    await prefs.setInt(_chaveContadorAcessos, novoValor);
    return novoValor;
  }

  /// Recupera a quantidade de acessos já registrada.
  Future<int> obterContadorAcessos() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_chaveContadorAcessos) ?? 0;
  }

  /// Salva a preferência de tema (true = escuro, false = claro).
  Future<void> salvarTemaEscuro(bool ativo) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_chaveTemaEscuro, ativo);
  }

  /// Recupera a preferência de tema salva (padrão: false / claro).
  Future<bool> obterTemaEscuro() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_chaveTemaEscuro) ?? false;
  }

  /// Verifica se é a primeira execução do aplicativo. Caso seja,
  /// marca a flag como "false" para que da próxima vez retorne
  /// que não é mais a primeira execução. Chamada pela SplashScreen
  /// logo na abertura do app.
  Future<bool> verificarPrimeiraExecucao() async {
    final prefs = await SharedPreferences.getInstance();
    final primeiraExecucao =
        prefs.getBool(_chavePrimeiraExecucao) ?? true;

    if (primeiraExecucao) {
      await prefs.setBool(_chavePrimeiraExecucao, false);
    }

    return primeiraExecucao;
  }

  /// Apenas LÊ a flag de primeira execução, sem alterá-la. Usada em
  /// telas informativas (como TelaPreferencias) para exibir se o
  /// app já havia sido aberto antes, sem interferir na lógica que a
  /// SplashScreen já executou.
  Future<bool> obterFlagPrimeiraExecucao() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_chavePrimeiraExecucao) ?? true;
  }
}

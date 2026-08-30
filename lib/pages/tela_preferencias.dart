// ==========================
// ARQUIVO: tela_preferencias.dart
// ==========================
//
// Tela que demonstra o uso do SharedPreferences: permite salvar o
// nome do usuário, exibe a quantidade de acessos ao aplicativo,
// permite alternar a preferência de tema (claro/escuro) e mostra
// se essa foi a primeira execução do aplicativo.

import 'package:flutter/material.dart';

import '../services/preferences_service.dart';

class TelaPreferencias extends StatefulWidget {
  const TelaPreferencias({super.key});

  @override
  State<TelaPreferencias> createState() => _TelaPreferenciasState();
}

class _TelaPreferenciasState extends State<TelaPreferencias> {
  final PreferencesService _preferencesService = PreferencesService();
  final TextEditingController _controladorNome = TextEditingController();

  int _contadorAcessos = 0;
  bool _temaEscuro = false;
  bool _primeiraExecucao = false;
  bool _carregando = true;

  @override
  void initState() {
    super.initState();
    _carregarPreferencias();
  }

  @override
  void dispose() {
    _controladorNome.dispose();
    super.dispose();
  }

  /// Lê todas as preferências salvas em SharedPreferences e
  /// atualiza a tela.
  Future<void> _carregarPreferencias() async {
    final nome = await _preferencesService.obterNomeUsuario();
    final acessos = await _preferencesService.obterContadorAcessos();
    final temaEscuro = await _preferencesService.obterTemaEscuro();

    // Apenas consulta (sem alterar) a flag de primeira execução; a
    // gravação/verificação real já ocorreu na SplashScreen.
    final primeiraExecucao =
        await _preferencesService.obterFlagPrimeiraExecucao();

    setState(() {
      _controladorNome.text = nome;
      _contadorAcessos = acessos;
      _temaEscuro = temaEscuro;
      _primeiraExecucao = primeiraExecucao;
      _carregando = false;
    });
  }

  Future<void> _salvarNome() async {
    await _preferencesService.salvarNomeUsuario(
      _controladorNome.text.trim(),
    );

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Nome salvo com sucesso!')),
    );
  }

  Future<void> _alternarTema(bool valor) async {
    await _preferencesService.salvarTemaEscuro(valor);
    setState(() => _temaEscuro = valor);

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          valor
              ? 'Preferência de tema escuro salva!'
              : 'Preferência de tema claro salva!',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Preferências (SharedPreferences)'),
      ),
      body: _carregando
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const Text(
                  'Meus dados',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _controladorNome,
                  decoration: const InputDecoration(
                    labelText: 'Seu nome',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.person),
                  ),
                ),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  onPressed: _salvarNome,
                  icon: const Icon(Icons.save),
                  label: const Text('Salvar nome'),
                ),
                const Divider(height: 40),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.numbers, color: Colors.indigo),
                    title: const Text('Quantidade de acessos'),
                    subtitle: Text('$_contadorAcessos acesso(s)'),
                  ),
                ),
                Card(
                  child: ListTile(
                    leading: Icon(
                      _primeiraExecucao
                          ? Icons.fiber_new
                          : Icons.check_circle,
                      color: _primeiraExecucao
                          ? Colors.orange
                          : Colors.green,
                    ),
                    title: const Text('Primeira execução?'),
                    subtitle: Text(_primeiraExecucao ? 'Sim' : 'Não'),
                  ),
                ),
                Card(
                  child: SwitchListTile(
                    secondary: const Icon(Icons.dark_mode),
                    title: const Text('Preferência de tema escuro'),
                    subtitle: const Text(
                      'Apenas demonstra a persistência da preferência.',
                    ),
                    value: _temaEscuro,
                    onChanged: _alternarTema,
                  ),
                ),
              ],
            ),
    );
  }
}

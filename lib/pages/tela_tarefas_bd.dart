// ==========================
// ARQUIVO: tela_tarefas_bd.dart
// ==========================
//
// Tela que demonstra o CRUD completo (Create, Read, Update, Delete)
// utilizando o banco de dados SQLite através da DatabaseHelper e da
// Model TarefaModel. Essa tela é independente da lista de tarefas em
// memória usada nas telas originais do app (Tarefa/TelaListaTarefas):
// aqui, tudo é persistido no arquivo .db do dispositivo, ou seja, as
// tarefas continuam salvas mesmo depois de fechar o aplicativo.

import 'package:flutter/material.dart';

import '../database/database_helper.dart';
import '../models/tarefa_model.dart';

class TelaTarefasBD extends StatefulWidget {
  const TelaTarefasBD({super.key});

  @override
  State<TelaTarefasBD> createState() => _TelaTarefasBDState();
}

class _TelaTarefasBDState extends State<TelaTarefasBD> {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  List<TarefaModel> _tarefas = [];
  bool _carregando = true;

  final List<String> _materias = const [
    'Matemática',
    'Português',
    'História',
    'Geografia',
    'Química',
    'Física',
    'Biologia',
  ];

  final List<String> _dias = const [
    'Segunda',
    'Terça',
    'Quarta',
    'Quinta',
    'Sexta',
  ];

  @override
  void initState() {
    super.initState();
    _carregarTarefas();
  }

  // ======================
  // READ - Carrega a lista de tarefas do SQLite
  // ======================
  Future<void> _carregarTarefas() async {
    setState(() => _carregando = true);
    final tarefas = await _dbHelper.listarTarefas();
    setState(() {
      _tarefas = tarefas;
      _carregando = false;
    });
  }

  // ======================
  // DELETE - Remove uma tarefa do SQLite
  // ======================
  Future<void> _excluirTarefa(TarefaModel tarefa) async {
    await _dbHelper.removerTarefa(tarefa.id!);
    await _carregarTarefas();

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Tarefa excluída do banco de dados!')),
    );
  }

  // ======================
  // CREATE / UPDATE - Abre um formulário (dialog) para
  // cadastrar uma nova tarefa ou editar uma existente
  // ======================
  Future<void> _abrirFormulario({TarefaModel? tarefaExistente}) async {
    final controladorTitulo = TextEditingController(
      text: tarefaExistente?.titulo ?? '',
    );
    String materia = tarefaExistente?.materia ?? _materias.first;
    String dia = tarefaExistente?.dia ?? _dias.first;
    bool urgente = tarefaExistente?.urgente ?? false;

    final bool? salvar = await showDialog<bool>(
      context: context,
      builder: (contextoDialog) {
        return StatefulBuilder(
          builder: (contextoDialog, setStateDialog) {
            return AlertDialog(
              title: Text(
                tarefaExistente == null
                    ? 'Nova Tarefa (SQLite)'
                    : 'Editar Tarefa (SQLite)',
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: controladorTitulo,
                      decoration: const InputDecoration(
                        labelText: 'Nome da tarefa',
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: materia,
                      decoration: const InputDecoration(
                        labelText: 'Matéria',
                      ),
                      items: _materias
                          .map((m) => DropdownMenuItem(
                                value: m,
                                child: Text(m),
                              ))
                          .toList(),
                      onChanged: (valor) {
                        setStateDialog(() => materia = valor!);
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: dia,
                      decoration: const InputDecoration(
                        labelText: 'Dia da semana',
                      ),
                      items: _dias
                          .map((d) => DropdownMenuItem(
                                value: d,
                                child: Text(d),
                              ))
                          .toList(),
                      onChanged: (valor) {
                        setStateDialog(() => dia = valor!);
                      },
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Urgente'),
                      value: urgente,
                      onChanged: (valor) {
                        setStateDialog(() => urgente = valor);
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(contextoDialog, false),
                  child: const Text('Cancelar'),
                ),
                ElevatedButton(
                  onPressed: () {
                    if (controladorTitulo.text.trim().isEmpty) return;
                    Navigator.pop(contextoDialog, true);
                  },
                  child: const Text('Salvar'),
                ),
              ],
            );
          },
        );
      },
    );

    if (salvar != true) return;

    if (tarefaExistente == null) {
      // CREATE
      final novaTarefa = TarefaModel(
        titulo: controladorTitulo.text.trim(),
        materia: materia,
        urgente: urgente,
        dia: dia,
      );
      await _dbHelper.inserirTarefa(novaTarefa);
    } else {
      // UPDATE
      final tarefaAtualizada = tarefaExistente.copyWith(
        titulo: controladorTitulo.text.trim(),
        materia: materia,
        urgente: urgente,
        dia: dia,
      );
      await _dbHelper.atualizarTarefa(tarefaAtualizada);
    }

    await _carregarTarefas();

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          tarefaExistente == null
              ? 'Tarefa cadastrada no banco de dados!'
              : 'Tarefa atualizada no banco de dados!',
        ),
      ),
    );
  }

  Future<void> _confirmarExclusao(TarefaModel tarefa) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir tarefa'),
        content: Text('Deseja excluir "${tarefa.titulo}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );

    if (confirmar == true) {
      await _excluirTarefa(tarefa);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tarefas (Banco SQLite)'),
      ),
      body: _carregando
          ? const Center(child: CircularProgressIndicator())
          : _tarefas.isEmpty
              ? const Center(
                  child: Text(
                    'Nenhuma tarefa cadastrada no banco de dados.\n'
                    'Toque no botão + para adicionar.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 16),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _carregarTarefas,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(10),
                    itemCount: _tarefas.length,
                    itemBuilder: (context, index) {
                      final tarefa = _tarefas[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          leading: Icon(
                            tarefa.urgente
                                ? Icons.priority_high
                                : Icons.book,
                            color:
                                tarefa.urgente ? Colors.red : Colors.indigo,
                          ),
                          title: Text(tarefa.titulo),
                          subtitle: Text(
                            'Matéria: ${tarefa.materia}\nDia: ${tarefa.dia}',
                          ),
                          isThreeLine: true,
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.edit,
                                    color: Colors.indigo),
                                onPressed: () => _abrirFormulario(
                                  tarefaExistente: tarefa,
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete,
                                    color: Colors.red),
                                onPressed: () => _confirmarExclusao(tarefa),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _abrirFormulario(),
        tooltip: 'Cadastrar nova tarefa',
        child: const Icon(Icons.add),
      ),
    );
  }
}

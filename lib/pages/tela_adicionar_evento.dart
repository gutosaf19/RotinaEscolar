// ==========================
// ARQUIVO: tela_adicionar_evento.dart
// ==========================
//
// Formulário para CADASTRAR ou EDITAR um evento do Calendário Escolar.
// Campos: título, descrição, categoria, matéria (opcional), data (com
// seletor de data), horário (opcional), prioridade e cor.
//
// As "datas importantes" (aniversários, reuniões, datas comemorativas...)
// usam este mesmo formulário: basta a categoria "Data importante".
//
// Os dados são gravados no SQLite (tabela "eventos") pelo DatabaseHelper.
// Ao salvar, a tela devolve a DATA do evento para quem a abriu, para o
// calendário ir direto ao mês certo e mostrar o evento imediatamente.

import 'package:flutter/material.dart';

import '../componentes/seletor_cor.dart';
import '../database/database_helper.dart';
import '../models/evento_model.dart';
import '../models/formato_data.dart';
import '../models/item_calendario.dart';

class TelaAdicionarEvento extends StatefulWidget {
  /// Evento a editar. Nulo = cadastrar um novo.
  final EventoModel? evento;

  /// Data sugerida ao cadastrar (ex.: o dia selecionado no calendário).
  final DateTime? dataInicial;

  /// Categoria sugerida ao cadastrar (ex.: "Data importante").
  final String? categoriaInicial;

  const TelaAdicionarEvento({
    super.key,
    this.evento,
    this.dataInicial,
    this.categoriaInicial,
  });

  @override
  State<TelaAdicionarEvento> createState() => _TelaAdicionarEventoState();
}

class _TelaAdicionarEventoState extends State<TelaAdicionarEvento> {
  final _formKey = GlobalKey<FormState>();
  final DatabaseHelper _db = DatabaseHelper.instance;

  late final TextEditingController _titulo;
  late final TextEditingController _descricao;

  late String _categoria;
  String? _materia;
  late DateTime _data;
  TimeOfDay? _horario;
  late String _prioridade;
  int? _cor;

  bool _salvando = false;

  bool get _editando => widget.evento != null;

  bool get _ehDataImportante =>
      _categoria == EventoModel.categoriaDataImportante;

  @override
  void initState() {
    super.initState();
    final e = widget.evento;
    _titulo = TextEditingController(text: e?.titulo ?? '');
    _descricao = TextEditingController(text: e?.descricao ?? '');
    _categoria = e?.categoria ??
        widget.categoriaInicial ??
        EventoModel.categorias.first;
    _materia = e?.materia;
    _data = e?.data ??
        FormatoData.somenteData(widget.dataInicial ?? DateTime.now());
    _prioridade = e?.prioridade ?? 'Média';
    _cor = e?.cor;

    // O horário é salvo como texto "HH:mm"; converte de volta ao editar.
    final h = e?.horario;
    if (h != null && h.contains(':')) {
      final partes = h.split(':');
      final hora = int.tryParse(partes[0]);
      final minuto = int.tryParse(partes[1]);
      if (hora != null && minuto != null) {
        _horario = TimeOfDay(hour: hora, minute: minuto);
      }
    }
  }

  @override
  void dispose() {
    _titulo.dispose();
    _descricao.dispose();
    super.dispose();
  }

  String _horarioTexto(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  // ======================
  // SELETORES
  // ======================

  Future<void> _escolherData() async {
    final escolhida = await showDatePicker(
      context: context,
      initialDate: _data,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: 'Data do evento',
    );
    if (escolhida != null && mounted) {
      setState(() => _data = FormatoData.somenteData(escolhida));
    }
  }

  Future<void> _escolherHorario() async {
    final escolhido = await showTimePicker(
      context: context,
      initialTime: _horario ?? const TimeOfDay(hour: 8, minute: 0),
      helpText: 'Horário do evento',
    );
    if (escolhido != null && mounted) {
      setState(() => _horario = escolhido);
    }
  }

  // ======================
  // SALVAR (CREATE / UPDATE no SQLite)
  // ======================

  Future<void> _salvar() async {
    if (_salvando) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _salvando = true);

    final evento = EventoModel(
      id: widget.evento?.id,
      titulo: _titulo.text.trim(),
      descricao: _descricao.text.trim(),
      categoria: _categoria,
      materia: _materia,
      data: _data,
      horario: _horario == null ? null : _horarioTexto(_horario!),
      prioridade: _prioridade,
      cor: _cor,
    );

    try {
      if (_editando) {
        await _db.atualizarEvento(evento); // UPDATE
      } else {
        await _db.inserirEvento(evento); // CREATE
      }
      if (!mounted) return;
      // Devolve a data para o calendário ir até ela.
      Navigator.pop(context, _data);
    } catch (_) {
      if (!mounted) return;
      setState(() => _salvando = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Não foi possível salvar. Tente novamente.'),
        ),
      );
    }
  }

  // ======================
  // INTERFACE
  // ======================

  Widget _secao(String titulo) {
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 8),
      child: Text(
        titulo,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final corCategoria = CoresCalendario.porCategoria(_categoria);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _editando
              ? (_ehDataImportante ? 'Editar data importante' : 'Editar evento')
              : (_ehDataImportante ? 'Marcar data importante' : 'Novo evento'),
        ),
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                TextFormField(
                  controller: _titulo,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: _ehDataImportante
                        ? 'Nome da data (ex.: Aniversário da Ana)'
                        : 'Título do evento',
                    border: const OutlineInputBorder(),
                    prefixIcon: const Icon(Icons.title),
                  ),
                  validator: (valor) {
                    if (valor == null || valor.trim().isEmpty) {
                      return 'Informe o título';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _descricao,
                  maxLines: 3,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Descrição ou observações (opcional)',
                    border: OutlineInputBorder(),
                    alignLabelWithHint: true,
                  ),
                ),

                _secao('Categoria'),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: EventoModel.categorias.map((c) {
                    final cor = CoresCalendario.porCategoria(c);
                    return ChoiceChip(
                      avatar: Icon(
                        CoresCalendario.iconeCategoria(c),
                        size: 18,
                        color: cor.shade700,
                      ),
                      label: Text(c),
                      selected: _categoria == c,
                      selectedColor: cor.shade100,
                      onSelected: (_) => setState(() => _categoria = c),
                    );
                  }).toList(),
                ),

                _secao('Matéria (opcional)'),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    ChoiceChip(
                      label: const Text('Nenhuma'),
                      selected: _materia == null,
                      onSelected: (_) => setState(() => _materia = null),
                    ),
                    ...EventoModel.materias.map(
                      (m) => ChoiceChip(
                        label: Text(m),
                        selected: _materia == m,
                        selectedColor: Colors.indigo.shade100,
                        onSelected: (_) => setState(() => _materia = m),
                      ),
                    ),
                  ],
                ),

                _secao('Data e horário'),
                Card(
                  margin: EdgeInsets.zero,
                  child: Column(
                    children: [
                      ListTile(
                        leading:
                            const Icon(Icons.event, color: Colors.indigo),
                        title: Text(FormatoData.dataBR(_data)),
                        subtitle: Text(FormatoData.diaSemanaCompleto(_data)),
                        trailing: const Icon(Icons.edit_calendar),
                        onTap: _escolherData,
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.access_time,
                            color: Colors.indigo),
                        title: Text(
                          _horario == null
                              ? 'Horário (opcional)'
                              : _horarioTexto(_horario!),
                        ),
                        trailing: _horario == null
                            ? const Icon(Icons.schedule)
                            : IconButton(
                                tooltip: 'Remover horário',
                                icon: const Icon(Icons.close),
                                onPressed: () =>
                                    setState(() => _horario = null),
                              ),
                        onTap: _escolherHorario,
                      ),
                    ],
                  ),
                ),

                _secao('Prioridade'),
                Wrap(
                  spacing: 8,
                  children: EventoModel.prioridades.map((p) {
                    final cor = p == 'Alta'
                        ? Colors.red
                        : (p == 'Média' ? Colors.orange : Colors.green);
                    return ChoiceChip(
                      avatar: Icon(Icons.flag, size: 18, color: cor.shade700),
                      label: Text(p),
                      selected: _prioridade == p,
                      selectedColor: cor.shade100,
                      onSelected: (_) => setState(() => _prioridade = p),
                    );
                  }).toList(),
                ),

                _secao('Cor no calendário'),
                SeletorCor(
                  selecionado: _cor,
                  permitirPadrao: true,
                  corPadrao: corCategoria.shade600,
                  aoMudar: (indice) => setState(() => _cor = indice),
                ),

                const SizedBox(height: 28),
                ElevatedButton.icon(
                  onPressed: _salvando ? null : _salvar,
                  icon: _salvando
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save),
                  label: Text(_editando ? 'Salvar alterações' : 'Salvar evento'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

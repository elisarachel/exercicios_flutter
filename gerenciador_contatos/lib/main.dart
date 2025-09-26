import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

void main() {
  runApp(const MainApp());
}

class Contato {
  final int id;
  final String nome;
  final String telefone;
  final String email;

  Contato({required this.id, required this.nome, required this.telefone, required this.email});

  factory Contato.fromJson(Map<String, dynamic> json) {
    return Contato(
      id: json['id'],
      nome: json['nome'],
      telefone: json['telefone'],
      email: json['email'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nome': nome,
      'telefone': telefone,
      'email': email,
    };
  }
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      home: ContatosPage(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class ContatosPage extends StatefulWidget {
  const ContatosPage({super.key});

  @override
  State<ContatosPage> createState() => _ContatosPageState();
}

class _ContatosPageState extends State<ContatosPage> {
  late Database db;
  List<Contato> contatos = [];
  bool loading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    _initDbAndSync();
  }

  Future<void> _initDbAndSync() async {
    try {
      db = await openDatabase(
        join(await getDatabasesPath(), 'contatos.db'),
        onCreate: (db, version) {
          return db.execute(
            'CREATE TABLE contatos(id INTEGER PRIMARY KEY, nome TEXT, telefone TEXT, email TEXT)',
          );
        },
        version: 1,
      );
      await _syncContatos();
    } catch (e) {
      setState(() {
        error = 'Erro ao inicializar banco: $e';
        loading = false;
      });
    }
  }

  Future<void> _syncContatos() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final response = await http.get(Uri.parse('http://localhost:3000/contatos'));
      if (response.statusCode == 200) {
        List<dynamic> apiContatos = json.decode(response.body);
        // Limpa e insere no SQLite
        await db.delete('contatos');
        for (var c in apiContatos) {
          await db.insert('contatos', Contato.fromJson(c).toMap());
        }
        // Carrega do SQLite
        final localContatos = await db.query('contatos');
        setState(() {
          contatos = localContatos.map((c) => Contato.fromJson(c)).toList();
          loading = false;
        });
      } else {
        throw Exception('Erro na API: ${response.statusCode}');
      }
    } catch (e) {
      setState(() {
        error = 'Erro ao sincronizar: $e';
        loading = false;
      });
    }
  }

  Future<void> _addContato(Contato contato) async {
    setState(() => loading = true);
    try {
      // Adiciona no SQLite
      await db.insert('contatos', contato.toMap());
      // Adiciona na API
      final response = await http.post(
        Uri.parse('http://localhost:3000/contatos'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'nome': contato.nome,
          'telefone': contato.telefone,
          'email': contato.email,
        }),
      );
      if (response.statusCode == 201) {
        await _syncContatos();
      } else {
        throw Exception('Erro ao adicionar na API');
      }
    } catch (e) {
      setState(() {
        error = 'Erro ao adicionar: $e';
        loading = false;
      });
    }
  }

  Future<void> _editContato(Contato contato) async {
    setState(() => loading = true);
    try {
      await db.update('contatos', contato.toMap(), where: 'id = ?', whereArgs: [contato.id]);
      final response = await http.put(
        Uri.parse('http://localhost:3000/contatos/${contato.id}'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'nome': contato.nome,
          'telefone': contato.telefone,
          'email': contato.email,
        }),
      );
      if (response.statusCode == 200) {
        await _syncContatos();
      } else {
        throw Exception('Erro ao editar na API');
      }
    } catch (e) {
      setState(() {
        error = 'Erro ao editar: $e';
        loading = false;
      });
    }
  }

  Future<void> _deleteContato(int id) async {
    setState(() => loading = true);
    try {
      await db.delete('contatos', where: 'id = ?', whereArgs: [id]);
      final response = await http.delete(Uri.parse('http://localhost:3000/contatos/$id'));
      if (response.statusCode == 200) {
        await _syncContatos();
      } else {
        throw Exception('Erro ao excluir na API');
      }
    } catch (e) {
      setState(() {
        error = 'Erro ao excluir: $e';
        loading = false;
      });
    }
  }

  void _openForm({Contato? contato}) async {
    final result = await showDialog<Contato>(
      context: this.context,
      builder: (context) => ContatoFormDialog(contato: contato),
    );
    if (result != null) {
      if (contato == null) {
        await _addContato(result);
      } else {
        await _editContato(result);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Contatos')),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : error != null
              ? Center(child: Text(error!))
              : ListView.builder(
                  itemCount: contatos.length,
                  itemBuilder: (context, idx) {
                    final contato = contatos[idx];
                    return ListTile(
                      title: Text(contato.nome),
                      subtitle: Text('${contato.telefone}\n${contato.email}'),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.edit),
                            onPressed: () => _openForm(contato: contato),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete),
                            onPressed: () => _deleteContato(contato.id),
                          ),
                        ],
                      ),
                    );
                  },
                ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openForm(),
        child: const Icon(Icons.add),
      ),
    );
  }
}

class ContatoFormDialog extends StatefulWidget {
  final Contato? contato;
  const ContatoFormDialog({super.key, this.contato});

  @override
  State<ContatoFormDialog> createState() => _ContatoFormDialogState();
}

class _ContatoFormDialogState extends State<ContatoFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController nomeController;
  late TextEditingController telefoneController;
  late TextEditingController emailController;

  @override
  void initState() {
    super.initState();
    nomeController = TextEditingController(text: widget.contato?.nome ?? '');
    telefoneController = TextEditingController(text: widget.contato?.telefone ?? '');
    emailController = TextEditingController(text: widget.contato?.email ?? '');
  }

  @override
  void dispose() {
    nomeController.dispose();
    telefoneController.dispose();
    emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.contato == null ? 'Novo Contato' : 'Editar Contato'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: nomeController,
              decoration: const InputDecoration(labelText: 'Nome'),
              validator: (v) => v == null || v.isEmpty ? 'Informe o nome' : null,
            ),
            TextFormField(
              controller: telefoneController,
              decoration: const InputDecoration(labelText: 'Telefone'),
              validator: (v) => v == null || v.isEmpty ? 'Informe o telefone' : null,
            ),
            TextFormField(
              controller: emailController,
              decoration: const InputDecoration(labelText: 'Email'),
              validator: (v) => v == null || v.isEmpty ? 'Informe o email' : null,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              final contato = Contato(
                id: widget.contato?.id ?? DateTime.now().millisecondsSinceEpoch,
                nome: nomeController.text,
                telefone: telefoneController.text,
                email: emailController.text,
              );
              Navigator.of(context).pop(contato);
            }
          },
          child: const Text('Salvar'),
        ),
      ],
    );
  }
}

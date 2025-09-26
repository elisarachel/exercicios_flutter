import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class Tarefa {
  final String id;
  final String titulo;
  final bool concluida;

  Tarefa({required this.id, required this.titulo, required this.concluida});

  factory Tarefa.fromJson(Map<String, dynamic> json) {
    return Tarefa(
      id: json['id'],
      titulo: json['titulo'],
      concluida: json['concluida'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'titulo': titulo,
      'concluida': concluida,
    };
  }
}

void main() {
  runApp(const MainApp());
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: TarefasScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class TarefasScreen extends StatefulWidget {
  const TarefasScreen({super.key});

  @override
  State<TarefasScreen> createState() => _TarefasScreenState();
}

class _TarefasScreenState extends State<TarefasScreen> {
  List<Tarefa> tarefas = [];
  bool loading = true;
  final apiUrl = 'http://localhost:3000/tarefas';

  @override
  void initState() {
    super.initState();
    fetchTarefas();
  }

  Future<void> fetchTarefas() async {
    setState(() => loading = true);
    try {
      final resp = await http.get(Uri.parse(apiUrl));
      if (resp.statusCode == 200) {
        final List data = json.decode(resp.body);
        tarefas = data.map((e) => Tarefa.fromJson(e)).toList();
      }
    } catch (e) {
      // erro
    }
    setState(() => loading = false);
  }

  Future<void> atualizarTarefa(Tarefa tarefa, bool concluida) async {
    final resp = await http.put(
      Uri.parse('$apiUrl/${tarefa.id}'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode({
        'titulo': tarefa.titulo,
        'concluida': concluida,
      }),
    );
    if (resp.statusCode == 200) {
      fetchTarefas();
    }
  }

  Future<void> adicionarTarefa(String titulo) async {
    final resp = await http.post(
      Uri.parse(apiUrl),
      headers: {'Content-Type': 'application/json'},
      body: json.encode({'titulo': titulo}),
    );
    if (resp.statusCode == 201) {
      fetchTarefas();
    }
  }

  Future<void> deletarTarefa(String id) async {
    final resp = await http.delete(Uri.parse('$apiUrl/$id'));
    if (resp.statusCode == 200) {
      fetchTarefas();
    }
  }

  void showAddDialog() {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Nova Tarefa'),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(hintText: 'Título da tarefa'),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
            },
            child: Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () {
              adicionarTarefa(controller.text);
              Navigator.pop(ctx);
            },
            child: Text('Adicionar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Gerenciador de Tarefas')),
      body: loading
          ? Center(child: CircularProgressIndicator())
          : ListView.builder(
              itemCount: tarefas.length,
              itemBuilder: (ctx, i) {
                final tarefa = tarefas[i];
                return ListTile(
                  leading: Checkbox(
                    value: tarefa.concluida,
                    onChanged: (val) {
                      atualizarTarefa(tarefa, val ?? false);
                    },
                  ),
                  title: Text(
                    tarefa.titulo,
                    style: TextStyle(
                      decoration: tarefa.concluida
                          ? TextDecoration.lineThrough
                          : null,
                    ),
                  ),
                  trailing: IconButton(
                    icon: Icon(Icons.delete, color: Colors.red),
                    onPressed: () => deletarTarefa(tarefa.id),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: showAddDialog,
        child: Icon(Icons.add),
      ),
    );
  }
}

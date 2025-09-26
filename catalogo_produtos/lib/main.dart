import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'dart:convert';

// Modelo de Produto
class Produto {
  final int id;
  final String nome;
  final double preco;
  final String descricao;

  Produto({
    required this.id,
    required this.nome,
    required this.preco,
    required this.descricao,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nome': nome,
      'preco': preco,
      'descricao': descricao,
    };
  }

  factory Produto.fromMap(Map<String, dynamic> map) {
    return Produto(
      id: map['id'],
      nome: map['nome'],
      preco: map['preco'] is int ? (map['preco'] as int).toDouble() : map['preco'],
      descricao: map['descricao'],
    );
  }
}

void main() {
  runApp(const MainApp());
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      home: ProdutoListScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class ProdutoListScreen extends StatefulWidget {
  const ProdutoListScreen({super.key});

  @override
  State<ProdutoListScreen> createState() => _ProdutoListScreenState();
}

class _ProdutoListScreenState extends State<ProdutoListScreen> {
  final String apiUrl = 'http://localhost:3000/produtos'; // Altere para IP do servidor se necessário
  List<Produto> produtos = [];
  Database? _db;

  @override
  void initState() {
    super.initState();
    _initDb();
    _syncProdutosFromApi();
  }

  Future<void> _syncProdutosFromApi() async {
    try {
      final response = await http.get(Uri.parse(apiUrl));
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        // Limpa banco local e insere todos da API
        if (_db != null) {
          await _db!.delete('produtos');
          for (var item in data) {
            final produto = Produto.fromMap(item);
            await _db!.insert('produtos', produto.toMap());
          }
          await _loadProdutos();
        }
      }
    } catch (e) {
      // Ignora erro se offline
    }
  }

  Future<void> _initDb() async {
    Directory documentsDirectory = await getApplicationDocumentsDirectory();
    String path = join(documentsDirectory.path, 'produtos.db');
    _db = await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE produtos (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            nome TEXT,
            preco REAL,
            descricao TEXT
          )
        ''');
      },
    );
    await _loadProdutos();
  }

  Future<void> _loadProdutos() async {
    if (_db == null) return;
    final List<Map<String, dynamic>> maps = await _db!.query('produtos');
    setState(() {
      produtos = maps.map((map) => Produto.fromMap(map)).toList();
    });
  }

  Future<void> _addProduto(Produto produto) async {
    if (_db == null) return;
    // Adiciona na API
    try {
      final response = await http.post(
        Uri.parse(apiUrl),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'nome': produto.nome,
          'preco': produto.preco,
          'descricao': produto.descricao,
        }),
      );
      if (response.statusCode == 200) {
        final id = json.decode(response.body)['id'] ?? 0;
        produto = Produto(
          id: id,
          nome: produto.nome,
          preco: produto.preco,
          descricao: produto.descricao,
        );
      }
    } catch (e) {
      // Se offline, salva localmente
    }
    await _db!.insert('produtos', produto.toMap());
    await _loadProdutos();
  }

  Future<void> _updateProduto(Produto produto) async {
    if (_db == null) return;
    // Atualiza na API
    try {
      await http.put(
        Uri.parse('$apiUrl/${produto.id}'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'nome': produto.nome,
          'preco': produto.preco,
          'descricao': produto.descricao,
        }),
      );
    } catch (e) {
      // Se offline, atualiza localmente
    }
    await _db!.update(
      'produtos',
      produto.toMap(),
      where: 'id = ?',
      whereArgs: [produto.id],
    );
    await _loadProdutos();
  }

  Future<void> _deleteProduto(int id) async {
    if (_db == null) return;
    // Remove na API
    try {
      await http.delete(Uri.parse('$apiUrl/$id'));
    } catch (e) {
      // Se offline, remove localmente
    }
    await _db!.delete(
      'produtos',
      where: 'id = ?',
      whereArgs: [id],
    );
    await _loadProdutos();
  }

  void _showEditDialog(Produto produto) {
    final nomeController = TextEditingController(text: produto.nome);
    final precoController = TextEditingController(text: produto.preco.toString());
    final descricaoController = TextEditingController(text: produto.descricao);

    showDialog(
      context: this.context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Editar Produto'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nomeController,
                  decoration: const InputDecoration(labelText: 'Nome'),
                ),
                TextField(
                  controller: precoController,
                  decoration: const InputDecoration(labelText: 'Preço'),
                  keyboardType: TextInputType.number,
                ),
                TextField(
                  controller: descricaoController,
                  decoration: const InputDecoration(labelText: 'Descrição'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              child: const Text('Cancelar'),
              onPressed: () => Navigator.of(context).pop(),
            ),
            ElevatedButton(
              child: const Text('Salvar'),
              onPressed: () async {
                final novoProduto = Produto(
                  id: produto.id,
                  nome: nomeController.text,
                  preco: double.tryParse(precoController.text) ?? 0.0,
                  descricao: descricaoController.text,
                );
                await _updateProduto(novoProduto);
                Navigator.of(context).pop();
              },
            ),
          ],
        );
      },
    );
  }

  void _showAddDialog() {
    final nomeController = TextEditingController();
    final precoController = TextEditingController();
    final descricaoController = TextEditingController();

    showDialog(
      context: this.context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Adicionar Produto'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nomeController,
                  decoration: const InputDecoration(labelText: 'Nome'),
                ),
                TextField(
                  controller: precoController,
                  decoration: const InputDecoration(labelText: 'Preço'),
                  keyboardType: TextInputType.number,
                ),
                TextField(
                  controller: descricaoController,
                  decoration: const InputDecoration(labelText: 'Descrição'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              child: const Text('Cancelar'),
              onPressed: () => Navigator.of(context).pop(),
            ),
            ElevatedButton(
              child: const Text('Adicionar'),
              onPressed: () async {
                final novoProduto = Produto(
                  id: 0,
                  nome: nomeController.text,
                  preco: double.tryParse(precoController.text) ?? 0.0,
                  descricao: descricaoController.text,
                );
                await _addProduto(novoProduto);
                Navigator.of(context).pop();
              },
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Catálogo de Produtos')),
      body: ListView.builder(
        itemCount: produtos.length,
        itemBuilder: (context, index) {
          final produto = produtos[index];
          return Card(
            margin: const EdgeInsets.all(8),
            child: ListTile(
              title: Text(produto.nome),
              subtitle: Text('R\$ ${produto.preco.toStringAsFixed(2)}\n${produto.descricao}'),
              isThreeLine: true,
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.edit),
                    onPressed: () {
                      _showEditDialog(produto);
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete),
                    onPressed: () async {
                      await _deleteProduto(produto.id);
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        child: const Icon(Icons.add),
        onPressed: _showAddDialog,
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

void main() {
  runApp(const MainApp());
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'App Notícias',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: const NoticiasScreen(),
    );
  }
}

class NoticiasScreen extends StatefulWidget {
  const NoticiasScreen({super.key});

  @override
  State<NoticiasScreen> createState() => _NoticiasScreenState();
}

class _NoticiasScreenState extends State<NoticiasScreen> {
  List<dynamic> noticias = [];
  bool loading = true;
  Database? db;
  Set<int> favoritosIds = {};

  @override
  void initState() {
    super.initState();
    initDb();
    fetchNoticias();
  }

  Future<void> initDb() async {
    db = await openDatabase(
      join(await getDatabasesPath(), 'favoritos.db'),
      onCreate: (db, version) {
        return db.execute(
          'CREATE TABLE favoritos(id INTEGER PRIMARY KEY, titulo TEXT, conteudo TEXT, autor TEXT)',
        );
      },
      version: 1,
    );
    await loadFavoritos();
    setState(() {}); // Atualiza para liberar navegação
  }

  Future<void> loadFavoritos() async {
    if (db == null) return;
    final List<Map<String, dynamic>> maps = await db!.query('favoritos');
    setState(() {
      favoritosIds = maps.map((e) => e['id'] as int).toSet();
    });
  }

  Future<void> fetchNoticias() async {
    setState(() => loading = true);
    try {
      final response = await http.get(Uri.parse('http://localhost:3000/noticias'));
      if (response.statusCode == 200) {
        setState(() {
          noticias = json.decode(response.body);
          loading = false;
        });
      } else {
        setState(() => loading = false);
      }
    } catch (e) {
      setState(() => loading = false);
    }
  }

  Future<void> favoritar(Map noticia) async {
    if (db == null) return;
    await db!.insert(
      'favoritos',
      {
        'id': noticia['id'],
        'titulo': noticia['titulo'],
        'conteudo': noticia['conteudo'],
        'autor': noticia['autor'],
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    await loadFavoritos();
    ScaffoldMessenger.of(context as BuildContext).showSnackBar(
      const SnackBar(content: Text('Artigo favoritado!')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notícias'),
        actions: [
          IconButton(
            icon: const Icon(Icons.star),
            onPressed: db == null
                ? null
                : () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => FavoritosScreen(db: db!)),
                    );
                  },
          ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              itemCount: noticias.length,
              itemBuilder: (context, index) {
                final noticia = noticias[index];
                final isFavorito = favoritosIds.contains(noticia['id']);
                return Card(
                  margin: const EdgeInsets.all(8),
                  child: ListTile(
                    title: Text(noticia['titulo'] ?? ''),
                    subtitle: Text(noticia['conteudo'] ?? ''),
                    trailing: IconButton(
                      icon: Icon(isFavorito ? Icons.star : Icons.star_border),
                      color: isFavorito ? Colors.amber : null,
                      onPressed: isFavorito || db == null
                          ? null
                          : () => favoritar(noticia),
                    ),
                  ),
                );
              },
            ),
    );
  }
}

class FavoritosScreen extends StatelessWidget {
  final Database db;
  const FavoritosScreen({super.key, required this.db});

  Future<List<Map<String, dynamic>>> getFavoritos() async {
    return await db.query('favoritos');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Meus Favoritos')),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: getFavoritos(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final favoritos = snapshot.data!;
          if (favoritos.isEmpty) {
            return const Center(child: Text('Nenhum favorito salvo'));
          }
          return ListView.builder(
            itemCount: favoritos.length,
            itemBuilder: (context, index) {
              final noticia = favoritos[index];
              return Card(
                margin: const EdgeInsets.all(8),
                child: ListTile(
                  title: Text(noticia['titulo'] ?? ''),
                  subtitle: Text(noticia['conteudo'] ?? ''),
                  trailing: const Icon(Icons.star, color: Colors.amber),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

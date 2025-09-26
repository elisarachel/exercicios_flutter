
import express from 'express';
import sqlite3pkg from 'sqlite3';
import cors from 'cors';
import path from 'path';
import { fileURLToPath } from 'url';

const sqlite3 = sqlite3pkg.verbose();

// Corrige __dirname para ES module
const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);

const app = express();
app.use(cors());
app.use(express.json());

const DB_PATH = path.join(__dirname, 'produtos.db');
const db = new sqlite3.Database(DB_PATH);

// Cria tabela se não existir
const createTable = () => {
  db.run(`CREATE TABLE IF NOT EXISTS produtos (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    nome TEXT,
    preco REAL,
    descricao TEXT
  )`);
};
createTable();

// GET /produtos
app.get('/produtos', (req, res) => {
  db.all('SELECT * FROM produtos', [], (err, rows) => {
    if (err) {
      return res.status(500).json({ error: err.message });
    }
    res.json(rows);
  });
});

// POST /produtos
app.post('/produtos', (req, res) => {
  const { nome, preco, descricao } = req.body;
  db.run(
    'INSERT INTO produtos (nome, preco, descricao) VALUES (?, ?, ?)',
    [nome, preco, descricao],
    function (err) {
      if (err) {
        return res.status(500).json({ error: err.message });
      }
      res.json({ id: this.lastID });
    }
  );
});

// PUT /produtos/:id
app.put('/produtos/:id', (req, res) => {
  const { nome, preco, descricao } = req.body;
  db.run(
    'UPDATE produtos SET nome = ?, preco = ?, descricao = ? WHERE id = ?',
    [nome, preco, descricao, req.params.id],
    function (err) {
      if (err) {
        return res.status(500).json({ error: err.message });
      }
      res.json({ changes: this.changes });
    }
  );
});

// DELETE /produtos/:id
app.delete('/produtos/:id', (req, res) => {
  db.run(
    'DELETE FROM produtos WHERE id = ?',
    [req.params.id],
    function (err) {
      if (err) {
        return res.status(500).json({ error: err.message });
      }
      res.json({ changes: this.changes });
    }
  );
});

const PORT = process.env.PORT || 3000;
app.listen(PORT, () => {
  console.log(`API rodando em http://localhost:${PORT}`);
});

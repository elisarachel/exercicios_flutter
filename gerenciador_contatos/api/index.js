const express = require('express');
const fs = require('fs');
const path = require('path');
const app = express();
const PORT = 3000;

app.use(express.json());

const DATA_FILE = path.join(__dirname, 'contatos.json');

// Função para ler contatos do arquivo JSON
function readContacts() {
  if (!fs.existsSync(DATA_FILE)) return [];
  const data = fs.readFileSync(DATA_FILE);
  return JSON.parse(data);
}

// Função para salvar contatos no arquivo JSON
function saveContacts(contatos) {
  fs.writeFileSync(DATA_FILE, JSON.stringify(contatos, null, 2));
}

// GET - Listar todos os contatos
app.get('/contatos', (req, res) => {
  try {
    const contatos = readContacts();
    res.json(contatos);
  } catch (err) {
    res.status(500).json({ error: 'Erro ao ler contatos.' });
  }
});

// POST - Adicionar novo contato
app.post('/contatos', (req, res) => {
  try {
    const contatos = readContacts();
    const novoContato = { ...req.body, id: Date.now() };
    contatos.push(novoContato);
    saveContacts(contatos);
    res.status(201).json(novoContato);
  } catch (err) {
    res.status(500).json({ error: 'Erro ao adicionar contato.' });
  }
});

// PUT - Editar contato
app.put('/contatos/:id', (req, res) => {
  try {
    const contatos = readContacts();
    const id = parseInt(req.params.id);
    const idx = contatos.findIndex(c => c.id === id);
    if (idx === -1) return res.status(404).json({ error: 'Contato não encontrado.' });
    contatos[idx] = { ...contatos[idx], ...req.body };
    saveContacts(contatos);
    res.json(contatos[idx]);
  } catch (err) {
    res.status(500).json({ error: 'Erro ao editar contato.' });
  }
});

// DELETE - Remover contato
app.delete('/contatos/:id', (req, res) => {
  try {
    const contatos = readContacts();
    const id = parseInt(req.params.id);
    const idx = contatos.findIndex(c => c.id === id);
    if (idx === -1) return res.status(404).json({ error: 'Contato não encontrado.' });
    const removido = contatos.splice(idx, 1);
    saveContacts(contatos);
    res.json(removido[0]);
  } catch (err) {
    res.status(500).json({ error: 'Erro ao remover contato.' });
  }
});

app.listen(PORT, () => {
  console.log(`API rodando em http://localhost:${PORT}`);
});

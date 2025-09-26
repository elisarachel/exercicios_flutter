import express from 'express';
import cors from 'cors';
import fs from 'fs';

const app = express();
const PORT = 3000;
const DATA_FILE = './tarefas.json';

app.use(cors());
app.use(express.json());

// Helper para ler tarefas
function readTarefas() {
  const data = fs.readFileSync(DATA_FILE, 'utf8');
  return JSON.parse(data);
}

// Helper para salvar tarefas
function writeTarefas(tarefas) {
  fs.writeFileSync(DATA_FILE, JSON.stringify(tarefas, null, 2));
}

// GET /tarefas
app.get('/tarefas', (req, res) => {
  const tarefas = readTarefas();
  res.json(tarefas);
});

// POST /tarefas
app.post('/tarefas', (req, res) => {
  const tarefas = readTarefas();
  const novaTarefa = {
    id: Date.now().toString(),
    titulo: req.body.titulo,
    concluida: false
  };
  tarefas.push(novaTarefa);
  writeTarefas(tarefas);
  res.status(201).json(novaTarefa);
});

// PUT /tarefas/:id
app.put('/tarefas/:id', (req, res) => {
  const tarefas = readTarefas();
  const idx = tarefas.findIndex(t => t.id === req.params.id);
  if (idx === -1) return res.status(404).json({ erro: 'Tarefa não encontrada' });
  tarefas[idx] = { ...tarefas[idx], ...req.body };
  writeTarefas(tarefas);
  res.json(tarefas[idx]);
});

// DELETE /tarefas/:id
app.delete('/tarefas/:id', (req, res) => {
  let tarefas = readTarefas();
  const idx = tarefas.findIndex(t => t.id === req.params.id);
  if (idx === -1) return res.status(404).json({ erro: 'Tarefa não encontrada' });
  const removida = tarefas[idx];
  tarefas = tarefas.filter(t => t.id !== req.params.id);
  writeTarefas(tarefas);
  res.json(removida);
});

app.listen(PORT, () => {
  console.log(`API rodando em http://localhost:${PORT}`);
});

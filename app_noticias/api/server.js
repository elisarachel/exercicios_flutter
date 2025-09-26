const express = require('express');
const axios = require('axios');
require('dotenv').config();
const app = express();
const PORT = 3000;

const NEWS_API_KEY = process.env.NEWS_API_KEY;

app.get('/noticias', async (req, res) => {
  try {
    const response = await axios.get(
      `https://newsapi.org/v2/top-headlines?country=br&apiKey=${NEWS_API_KEY}`
    );
    // Mapeando para o formato desejado
    const noticias = response.data.articles.map((artigo, idx) => ({
      id: idx + 1,
      titulo: artigo.title,
      conteudo: artigo.description,
      autor: artigo.author || 'Desconhecido',
    }));
    res.json(noticias);
  } catch (error) {
    res.status(500).json({ error: 'Erro ao buscar notícias.' });
  }
});

app.listen(PORT, () => {
  console.log(`API de notícias rodando em http://localhost:${PORT}`);
});

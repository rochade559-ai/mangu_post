const express = require('express');
const cors = require('cors');
const mongoose = require('mongoose');
require('dotenv').config();

const app = express();
const PORT = process.env.PORT || 3000;

// Middleware
app.use(cors());
app.use(express.json());
app.use(express.static('public'));  // ← LINHA ADICIONADA PARA O FRONTEND

// Conectar ao MongoDB
mongoose.connect(process.env.MONGO_URI)
  .then(() => console.log('✅ Conectado ao MongoDB Atlas!'))
  .catch(err => console.error('❌ Erro ao conectar ao MongoDB:', err));

// Definir o Schema (estrutura) do usuário
const usuarioSchema = new mongoose.Schema({
  nome: { type: String, required: true },
  email: { type: String, required: true, unique: true }
});

// Criar o modelo
const Usuario = mongoose.model('Usuario', usuarioSchema);

// Rota de teste
app.get('/', (req, res) => {
  res.json({ 
    message: '🚀 API do MANGU POST com MongoDB!',
    status: 'online',
    versao: '2.0.0'
  });
});

// =============================================
// ROTAS DE USUÁRIOS COM MONGODB
// =============================================

// GET - Listar todos os usuários
app.get('/usuarios', async (req, res) => {
  try {
    const usuarios = await Usuario.find();
    res.json(usuarios);
  } catch (error) {
    res.status(500).json({ erro: 'Erro ao buscar usuários' });
  }
});

// GET - Buscar um usuário por ID
app.get('/usuarios/:id', async (req, res) => {
  try {
    const usuario = await Usuario.findById(req.params.id);
    if (!usuario) {
      return res.status(404).json({ erro: 'Usuário não encontrado' });
    }
    res.json(usuario);
  } catch (error) {
    res.status(500).json({ erro: 'Erro ao buscar usuário' });
  }
});

// POST - Criar um novo usuário
app.post('/usuarios', async (req, res) => {
  try {
    const { nome, email } = req.body;
    
    if (!nome || !email) {
      return res.status(400).json({ erro: 'Nome e email são obrigatórios' });
    }
    
    const novoUsuario = new Usuario({ nome, email });
    await novoUsuario.save();
    
    res.status(201).json(novoUsuario);
  } catch (error) {
    if (error.code === 11000) {
      res.status(400).json({ erro: 'Email já cadastrado' });
    } else {
      res.status(500).json({ erro: 'Erro ao criar usuário' });
    }
  }
});

// PUT - Atualizar um usuário
app.put('/usuarios/:id', async (req, res) => {
  try {
    const { nome, email } = req.body;
    
    if (!nome || !email) {
      return res.status(400).json({ erro: 'Nome e email são obrigatórios' });
    }
    
    const usuario = await Usuario.findByIdAndUpdate(
      req.params.id,
      { nome, email },
      { new: true, runValidators: true }
    );
    
    if (!usuario) {
      return res.status(404).json({ erro: 'Usuário não encontrado' });
    }
    
    res.json({
      mensagem: '✅ Usuário atualizado com sucesso!',
      usuario
    });
  } catch (error) {
    res.status(500).json({ erro: 'Erro ao atualizar usuário' });
  }
});

// DELETE - Remover um usuário
app.delete('/usuarios/:id', async (req, res) => {
  try {
    const usuario = await Usuario.findByIdAndDelete(req.params.id);
    
    if (!usuario) {
      return res.status(404).json({ erro: 'Usuário não encontrado' });
    }
    
    res.json({
      mensagem: '✅ Usuário removido com sucesso!',
      usuario
    });
  } catch (error) {
    res.status(500).json({ erro: 'Erro ao remover usuário' });
  }
});

// Iniciar servidor
app.listen(PORT, () => {
  console.log(`✅ Servidor rodando em http://localhost:${PORT}`);
});
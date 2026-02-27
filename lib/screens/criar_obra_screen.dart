import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:io';

class CriarObraScreen extends StatefulWidget {
  const CriarObraScreen({super.key});

  @override
  State<CriarObraScreen> createState() => _CriarObraScreenState();
}

class _CriarObraScreenState extends State<CriarObraScreen> {
  final _formKey = GlobalKey<FormState>();
  final _tituloController = TextEditingController();
  final _descricaoController = TextEditingController();

  String _tipoObra = 'livro'; // 'livro' ou 'manga'
  File? _arquivoSelecionado;
  String _nomeArquivo = '';
  bool _isLoading = false;
  bool _isCriador = false;
  String? _userId;

  @override
  void initState() {
    super.initState();
    _verificarUsuario();
  }

  Future<void> _verificarUsuario() async {
    User? user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      // Verificar se é criador
      DocumentSnapshot doc = await FirebaseFirestore.instance
          .collection('usuarios')
          .doc(user.uid)
          .get();

      setState(() {
        _userId = user.uid;
        _isCriador = doc['tipo'] == 'criador';
      });
    }
  }

  Future<void> _selecionarArquivo() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: _tipoObra == 'livro'
          ? ['pdf']
          : ['png', 'jpg', 'jpeg'],
    );

    if (result != null) {
      setState(() {
        _arquivoSelecionado = File(result.files.single.path!);
        _nomeArquivo = result.files.single.name;
      });
    }
  }

  Future<void> _publicarObra() async {
    if (!_formKey.currentState!.validate()) return;
    if (_arquivoSelecionado == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Selecione um arquivo!'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      // 1. Upload do arquivo para o Storage
      String fileName =
          '${DateTime.now().millisecondsSinceEpoch}_$_nomeArquivo';
      Reference storageRef = FirebaseStorage.instance
          .ref()
          .child('obras')
          .child(_tipoObra)
          .child(_userId!)
          .child(fileName);

      UploadTask uploadTask = storageRef.putFile(_arquivoSelecionado!);
      TaskSnapshot snapshot = await uploadTask;
      String downloadUrl = await snapshot.ref.getDownloadURL();

      // 2. Salvar dados da obra no Firestore
      await FirebaseFirestore.instance.collection('obras').add({
        'titulo': _tituloController.text.trim(),
        'descricao': _descricaoController.text.trim(),
        'tipo': _tipoObra,
        'criadorId': _userId,
        'arquivoUrl': downloadUrl,
        'nomeArquivo': _nomeArquivo,
        'dataPublicacao': FieldValue.serverTimestamp(),
        'stats': {'visualizacoes': 0, 'avaliacoes': 0, 'mediaAvaliacoes': 0},
        'capitulos': 0,
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Obra publicada com sucesso!'),
            backgroundColor: Color(0xFFFFD93D),
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao publicar: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_isCriador) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Acesso Negado'),
          backgroundColor: Colors.transparent,
        ),
        body: const Center(
          child: Text('Apenas criadores podem publicar obras.'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Publicar Nova Obra'),
        backgroundColor: Colors.transparent,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Tipo de obra
                const Text('Tipo de obra:', style: TextStyle(fontSize: 16)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: RadioListTile<String>(
                        title: const Text('Livro (PDF)'),
                        value: 'livro',
                        groupValue: _tipoObra,
                        onChanged: (value) {
                          setState(() {
                            _tipoObra = value!;
                            _arquivoSelecionado = null;
                            _nomeArquivo = '';
                          });
                        },
                      ),
                    ),
                    Expanded(
                      child: RadioListTile<String>(
                        title: const Text('Mangá (Imagens)'),
                        value: 'manga',
                        groupValue: _tipoObra,
                        onChanged: (value) {
                          setState(() {
                            _tipoObra = value!;
                            _arquivoSelecionado = null;
                            _nomeArquivo = '';
                          });
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Título
                TextFormField(
                  controller: _tituloController,
                  decoration: InputDecoration(
                    labelText: 'Título da obra',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    focusedBorder: const OutlineInputBorder(
                      borderSide: BorderSide(
                        color: Color(0xFFFFD93D),
                        width: 2,
                      ),
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Campo obrigatório';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Descrição
                TextFormField(
                  controller: _descricaoController,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: 'Descrição',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    focusedBorder: const OutlineInputBorder(
                      borderSide: BorderSide(
                        color: Color(0xFFFFD93D),
                        width: 2,
                      ),
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Campo obrigatório';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 20),

                // Selecionar arquivo
                Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.white24),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    children: [
                      ListTile(
                        leading: Icon(
                          _tipoObra == 'livro'
                              ? Icons.picture_as_pdf
                              : Icons.image,
                          color: const Color(0xFFFFD93D),
                          size: 30,
                        ),
                        title: Text(
                          _nomeArquivo.isEmpty
                              ? _tipoObra == 'livro'
                                    ? 'Nenhum PDF selecionado'
                                    : 'Nenhuma imagem selecionada'
                              : _nomeArquivo,
                          style: const TextStyle(fontSize: 14),
                        ),
                        trailing: ElevatedButton(
                          onPressed: _selecionarArquivo,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFFFD93D),
                            foregroundColor: Colors.black,
                          ),
                          child: Text(
                            _tipoObra == 'livro'
                                ? 'Escolher PDF'
                                : 'Escolher Imagem',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 30),

                // Botão publicar
                SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _publicarObra,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFF6B6B),
                      foregroundColor: Colors.black,
                    ),
                    child: _isLoading
                        ? const CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              Colors.black,
                            ),
                          )
                        : const Text(
                            'PUBLICAR OBRA',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

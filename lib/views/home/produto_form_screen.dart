import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ProdutoFormScreen extends StatefulWidget {
  // Recebemos dados opcionais. Se vierem, é EDICAO. Se não, é CRIAÇÃO.
  final String? docId;
  final Map<String, dynamic>? produtoEdicao;

  const ProdutoFormScreen({super.key, this.docId, this.produtoEdicao});

  @override
  State<ProdutoFormScreen> createState() => _ProdutoFormScreenState();
}

class _ProdutoFormScreenState extends State<ProdutoFormScreen> {
  final _formKey = GlobalKey<FormState>();

  final _codigoController = TextEditingController();
  final _nomeController = TextEditingController();
  final _qtdController = TextEditingController();
  final _minController = TextEditingController();
  final _precoController = TextEditingController();

  String? _categoriaSelecionada;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    // Se recebemos dados de edição, preenchemos os campos
    if (widget.produtoEdicao != null) {
      final dados = widget.produtoEdicao!;
      _codigoController.text = dados['codigo'] ?? '';
      _nomeController.text = dados['nome'] ?? '';
      _qtdController.text = (dados['qtd'] ?? 0).toString();
      _minController.text = (dados['min'] ?? 0).toString();
      _precoController.text = (dados['preco'] ?? 0.0).toString().replaceAll(
        '.',
        ',',
      );

      // Só preenche a categoria se ela ainda existir
      _categoriaSelecionada = dados['categoria'];
    }
  }

  Future<void> _salvarProduto() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isSaving = true);

      try {
        final dadosParaSalvar = {
          'codigo': _codigoController.text,
          'nome': _nomeController.text,
          'categoria': _categoriaSelecionada ?? 'Geral',
          'qtd': int.parse(_qtdController.text),
          'min': int.parse(_minController.text),
          'preco': double.parse(_precoController.text.replaceAll(',', '.')),
          // Não atualizamos a data_criacao na edição para manter o histórico
        };

        if (widget.docId == null) {
          // --- MODO CRIAÇÃO (ADD) ---
          dadosParaSalvar['data_criacao'] =
              FieldValue.serverTimestamp(); // Só cria data no novo
          await FirebaseFirestore.instance
              .collection('produtos')
              .add(dadosParaSalvar);
        } else {
          // --- MODO EDIÇÃO (UPDATE) ---
          await FirebaseFirestore.instance
              .collection('produtos')
              .doc(widget.docId)
              .update(dadosParaSalvar);
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                widget.docId == null
                    ? 'Produto criado!'
                    : 'Produto atualizado!',
              ),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.of(context).pop();
        }
      } catch (e) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.docId != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isEditing ? 'Editar Produto' : 'Novo Item',
          style: GoogleFonts.montserrat(color: Colors.white),
        ),
        backgroundColor: Colors.indigo[900],
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              TextFormField(
                controller: _codigoController,
                decoration: const InputDecoration(
                  labelText: 'Código / SKU',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.qr_code),
                ),
                validator: (v) => v!.isEmpty ? 'Obrigatório' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nomeController,
                decoration: const InputDecoration(
                  labelText: 'Nome do Produto',
                  border: OutlineInputBorder(),
                ),
                validator: (v) => v!.isEmpty ? 'Obrigatório' : null,
              ),
              const SizedBox(height: 16),

              // STREAMBUILDER PARA CATEGORIAS
              StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('categorias')
                    .orderBy('nome')
                    .snapshots(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData)
                    return const Center(child: CircularProgressIndicator());

                  List<DropdownMenuItem<String>> menuItems = [];
                  for (var doc in snapshot.data!.docs) {
                    String nomeCat = doc['nome'];
                    menuItems.add(
                      DropdownMenuItem(value: nomeCat, child: Text(nomeCat)),
                    );
                  }

                  // Garante que a categoria selecionada ainda é válida, senão limpa
                  // Isso evita erro se você deletou a categoria "Bebidas" mas o produto ainda era dela
                  if (_categoriaSelecionada != null &&
                      !menuItems.any(
                        (item) => item.value == _categoriaSelecionada,
                      )) {
                    // Adiciona a categoria antiga temporariamente para não quebrar o form
                    menuItems.add(
                      DropdownMenuItem(
                        value: _categoriaSelecionada,
                        child: Text("$_categoriaSelecionada (Arquivado)"),
                      ),
                    );
                  }

                  return DropdownButtonFormField<String>(
                    value: _categoriaSelecionada,
                    decoration: const InputDecoration(
                      labelText: 'Categoria / Grupo',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.category),
                    ),
                    items: menuItems,
                    onChanged: (val) =>
                        setState(() => _categoriaSelecionada = val),
                    validator: (v) =>
                        v == null ? 'Selecione uma categoria' : null,
                  );
                },
              ),

              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _qtdController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Qtd Atual',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) => v!.isEmpty ? 'Obrigatório' : null,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextFormField(
                      controller: _minController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Qtd Mínima',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) => v!.isEmpty ? 'Obrigatório' : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _precoController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Preço (R\$)',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.attach_money),
                ),
              ),
              const SizedBox(height: 32),
              SizedBox(
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: _isSaving ? null : _salvarProduto,
                  icon: const Icon(Icons.save, color: Colors.white),
                  label: Text(
                    isEditing ? 'SALVAR ALTERAÇÕES' : 'CRIAR PRODUTO',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.indigo[900],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

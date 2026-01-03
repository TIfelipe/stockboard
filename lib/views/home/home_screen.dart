import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'produto_form_screen.dart';
import 'lixeira_screen.dart';
import 'historico_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _filtroAtual = 'Todos';

  Future<void> _registrarLog(String acao, String produto, int qtd) async {
    final user = FirebaseAuth.instance.currentUser;
    final emailUsuario = user?.email ?? 'Desconhecido';
    await FirebaseFirestore.instance.collection('historico').add({
      'acao': acao,
      'produto': produto,
      'qtd': qtd,
      'usuario': emailUsuario,
      'data': FieldValue.serverTimestamp(),
    });
  }

  void _adicionarCategoria() {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Nova Categoria'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(hintText: 'Ex: Bebidas...'),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (controller.text.isNotEmpty) {
                await FirebaseFirestore.instance.collection('categorias').add({
                  'nome': controller.text.trim(),
                  'data_criacao': FieldValue.serverTimestamp(),
                });
                if (mounted) Navigator.pop(context);
              }
            },
            child: const Text('Criar'),
          ),
        ],
      ),
    );
  }

  void _realizarBaixaEstoque(String docId, int qtdAtual, String nomeProduto) {
    final qtdController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Baixa: $nomeProduto'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Atual: $qtdAtual un',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: qtdController,
              keyboardType: TextInputType.number,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Qtd a remover',
                border: OutlineInputBorder(),
                suffixIcon: Icon(
                  Icons.remove_circle_outline,
                  color: Colors.indigo,
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.indigo[900],
            ),
            onPressed: () async {
              int? qtdBaixa = int.tryParse(qtdController.text);
              if (qtdBaixa != null && qtdBaixa > 0) {
                int novaQtd = qtdAtual - qtdBaixa;
                await FirebaseFirestore.instance
                    .collection('produtos')
                    .doc(docId)
                    .update({'qtd': novaQtd});
                await _registrarLog('SAIDA', nomeProduto, qtdBaixa);
                if (mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Removidos $qtdBaixa itens')),
                  );
                }
              }
            },
            child: const Text(
              'CONFIRMAR',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  void _realizarEntradaEstoque(String docId, int qtdAtual, String nomeProduto) {
    final qtdController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Entrada: $nomeProduto'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Atual: $qtdAtual un',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: qtdController,
              keyboardType: TextInputType.number,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Qtd a adicionar',
                border: OutlineInputBorder(),
                suffixIcon: Icon(Icons.add_circle_outline, color: Colors.green),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green[700]),
            onPressed: () async {
              int? qtdEntrada = int.tryParse(qtdController.text);
              if (qtdEntrada != null && qtdEntrada > 0) {
                await FirebaseFirestore.instance
                    .collection('produtos')
                    .doc(docId)
                    .update({'qtd': qtdAtual + qtdEntrada});
                await _registrarLog('ENTRADA', nomeProduto, qtdEntrada);
                if (mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Estoque atualizado!'),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              }
            },
            child: const Text(
              'ADICIONAR',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  void _moverParaLixeira(String docId, Map<String, dynamic> dadosProduto) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Mover para Lixeira?'),
        content: Text(
          'O item "${dadosProduto['nome']}" irá para reciclagem por 30 dias.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () async {
              dadosProduto['data_exclusao'] = FieldValue.serverTimestamp();
              dadosProduto['deletado_por'] =
                  FirebaseAuth.instance.currentUser?.email;
              await FirebaseFirestore.instance
                  .collection('lixeira')
                  .add(dadosProduto);
              await FirebaseFirestore.instance
                  .collection('produtos')
                  .doc(docId)
                  .delete();
              await _registrarLog(
                'LIXEIRA',
                dadosProduto['nome'],
                dadosProduto['qtd'],
              );
              if (mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Movido para a lixeira!')),
                );
              }
            },
            child: const Text(
              'MOVER',
              style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: Text(
          'StockBoard',
          style: GoogleFonts.montserrat(
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        backgroundColor: Colors.indigo[900],
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.history, color: Colors.white),
            tooltip: 'Histórico',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (context) => const HistoricoScreen()),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.recycling, color: Colors.white),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (context) => const LixeiraScreen()),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.exit_to_app, color: Colors.white),
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.indigo[900],
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (context) => const ProdutoFormScreen()),
        ),
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: Column(
        children: [
          Container(
            color: Colors.indigo[900],
            height: 70,
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('categorias')
                  .orderBy('nome')
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) return const SizedBox();
                if (snapshot.connectionState == ConnectionState.waiting)
                  return const Center(
                    child: CircularProgressIndicator(color: Colors.white),
                  );
                final docs = snapshot.data!.docs;
                return ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  itemCount: docs.length + 2,
                  itemBuilder: (context, index) {
                    if (index == 0)
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          label: const Text('Todos'),
                          selected: _filtroAtual == 'Todos',
                          onSelected: (_) =>
                              setState(() => _filtroAtual = 'Todos'),
                          backgroundColor: Colors.indigo[800],
                          selectedColor: Colors.white,
                          checkmarkColor: Colors.indigo[900],
                          labelStyle: TextStyle(
                            color: _filtroAtual == 'Todos'
                                ? Colors.indigo[900]
                                : Colors.white70,
                            fontWeight: FontWeight.bold,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                            side: BorderSide.none,
                          ),
                        ),
                      );
                    if (index == docs.length + 1)
                      return Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: IconButton(
                          onPressed: _adicionarCategoria,
                          icon: const Icon(
                            Icons.add_circle,
                            color: Colors.white,
                            size: 32,
                          ),
                        ),
                      );
                    final cat = docs[index - 1]['nome'];
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: Text(cat),
                        selected: _filtroAtual == cat,
                        onSelected: (_) => setState(() => _filtroAtual = cat),
                        backgroundColor: Colors.indigo[800],
                        selectedColor: Colors.white,
                        checkmarkColor: Colors.indigo[900],
                        labelStyle: TextStyle(
                          color: _filtroAtual == cat
                              ? Colors.indigo[900]
                              : Colors.white70,
                          fontWeight: FontWeight.bold,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                          side: BorderSide.none,
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('produtos')
                  .orderBy('data_criacao', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError)
                  return const Center(child: Text('Erro ao carregar!'));
                if (snapshot.connectionState == ConnectionState.waiting)
                  return const Center(child: CircularProgressIndicator());
                final docs = snapshot.data!.docs;
                final filtrados = _filtroAtual == 'Todos'
                    ? docs
                    : docs
                          .where(
                            (d) =>
                                (d.data() as Map)['categoria'] == _filtroAtual,
                          )
                          .toList();
                if (filtrados.isEmpty)
                  return const Center(
                    child: Text('Nenhum produto encontrado.'),
                  );
                return ListView.builder(
                  padding: const EdgeInsets.all(8),
                  itemCount: filtrados.length,
                  itemBuilder: (context, index) {
                    final doc = filtrados[index];
                    final item = doc.data() as Map<String, dynamic>;
                    final docId = doc.id;
                    final bool isLowStock =
                        (item['qtd'] ?? 0) <= (item['min'] ?? 0);
                    return Card(
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (context) => ProdutoFormScreen(
                              docId: docId,
                              produtoEdicao: item,
                            ),
                          ),
                        ),
                        leading: CircleAvatar(
                          backgroundColor: isLowStock
                              ? Colors.red[100]
                              : Colors.indigo[50],
                          child: Icon(
                            isLowStock ? Icons.warning : Icons.inventory_2,
                            color: isLowStock ? Colors.red : Colors.indigo[900],
                            size: 20,
                          ),
                        ),
                        title: Text(
                          item['nome'] ?? 'Sem nome',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          'Cod: ${item['codigo']} | ${item['categoria']}\nR\$ ${(item['preco'] ?? 0).toStringAsFixed(2)}',
                        ),
                        isThreeLine: true,
                        trailing: SizedBox(
                          width: 160,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              IconButton(
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(),
                                icon: const Icon(
                                  Icons.remove_circle_outline,
                                  color: Colors.indigo,
                                ),
                                onPressed: () => _realizarBaixaEstoque(
                                  docId,
                                  item['qtd'],
                                  item['nome'],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    '${item['qtd']}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                      color: isLowStock
                                          ? Colors.red
                                          : Colors.black87,
                                    ),
                                  ),
                                  if (isLowStock)
                                    const Text(
                                      'REPOR!',
                                      style: TextStyle(
                                        fontSize: 8,
                                        color: Colors.red,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(width: 8),
                              IconButton(
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(),
                                icon: const Icon(
                                  Icons.add_circle_outline,
                                  color: Colors.green,
                                ),
                                onPressed: () => _realizarEntradaEstoque(
                                  docId,
                                  item['qtd'],
                                  item['nome'],
                                ),
                              ),
                              const SizedBox(width: 12),
                              IconButton(
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(),
                                icon: const Icon(
                                  Icons.delete_outline,
                                  color: Colors.grey,
                                  size: 20,
                                ),
                                onPressed: () => _moverParaLixeira(docId, item),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

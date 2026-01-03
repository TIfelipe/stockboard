import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class LixeiraScreen extends StatefulWidget {
  const LixeiraScreen({super.key});

  @override
  State<LixeiraScreen> createState() => _LixeiraScreenState();
}

class _LixeiraScreenState extends State<LixeiraScreen> {
  @override
  void initState() {
    super.initState();
    _limparLixoVelho();
  }

  // --- FAXINA AUTOMÁTICA (30 DIAS) ---
  // Roda assim que abre a tela para limpar itens vencidos
  Future<void> _limparLixoVelho() async {
    final trintaDiasAtras = DateTime.now().subtract(const Duration(days: 30));

    // Busca itens onde 'data_exclusao' é anterior a 30 dias atrás
    final snapshot = await FirebaseFirestore.instance
        .collection('lixeira')
        .where('data_exclusao', isLessThan: Timestamp.fromDate(trintaDiasAtras))
        .get();

    if (snapshot.docs.isNotEmpty) {
      for (var doc in snapshot.docs) {
        await doc.reference.delete(); // Tchau, lixo velho!
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${snapshot.docs.length} itens antigos foram reciclados automaticamente.',
            ),
          ),
        );
      }
    }
  }

  // --- RESTAURAR PRODUTO ---
  Future<void> _restaurarItem(String docId, Map<String, dynamic> dados) async {
    // Remove o campo de controle da lixeira antes de voltar
    dados.remove('data_exclusao');

    await FirebaseFirestore.instance
        .collection('produtos')
        .add(dados); // Cria de novo na home
    await FirebaseFirestore.instance
        .collection('lixeira')
        .doc(docId)
        .delete(); // Tira da lixeira

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Item restaurado com sucesso!'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  // --- EXCLUIR DEFINITIVAMENTE ---
  Future<void> _excluirParaSempre(String docId) async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir Definitivamente?'),
        content: const Text(
          'Isso apagará o registro para sempre. Não há volta.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () async {
              await FirebaseFirestore.instance
                  .collection('lixeira')
                  .doc(docId)
                  .delete();
              if (mounted) Navigator.pop(context);
            },
            child: const Text('APAGAR', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Lixeira (Reciclagem)',
          style: GoogleFonts.montserrat(color: Colors.white),
        ),
        backgroundColor:
            Colors.grey[800], // Cor cinza escuro para indicar lixeira
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('lixeira')
            .orderBy('data_exclusao', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData)
            return const Center(child: CircularProgressIndicator());

          final docs = snapshot.data!.docs;

          if (docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.recycling, size: 80, color: Colors.grey[300]),
                  const SizedBox(height: 16),
                  Text(
                    'A lixeira está vazia.',
                    style: TextStyle(color: Colors.grey[600], fontSize: 18),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final doc = docs[index];
              final dados = doc.data() as Map<String, dynamic>;
              final docId = doc.id;

              // Calcula dias restantes (visual)
              Timestamp? dataExclusao = dados['data_exclusao'];
              String textoData = '---';
              if (dataExclusao != null) {
                final dataEx = dataExclusao.toDate();
                final dataLimite = dataEx.add(const Duration(days: 30));
                final diasRestantes = dataLimite
                    .difference(DateTime.now())
                    .inDays;
                textoData = 'Expira em $diasRestantes dias';
              }

              return Card(
                elevation: 0,
                color: Colors.grey[200],
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  leading: const Icon(Icons.delete_outline, color: Colors.grey),
                  title: Text(
                    dados['nome'] ?? 'Sem nome',
                    style: const TextStyle(
                      decoration: TextDecoration.lineThrough,
                    ),
                  ),
                  subtitle: Text(
                    textoData,
                    style: const TextStyle(fontSize: 12, color: Colors.orange),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Botão Restaurar
                      IconButton(
                        icon: const Icon(Icons.restore, color: Colors.green),
                        tooltip: 'Restaurar',
                        onPressed: () => _restaurarItem(docId, dados),
                      ),
                      // Botão Apagar
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.red),
                        tooltip: 'Excluir para sempre',
                        onPressed: () => _excluirParaSempre(docId),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

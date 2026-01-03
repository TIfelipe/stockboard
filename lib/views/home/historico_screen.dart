import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class HistoricoScreen extends StatelessWidget {
  const HistoricoScreen({super.key});

  // Função auxiliar para formatar a data (simples, sem precisar baixar pacotes extras)
  String _formatarData(Timestamp? timestamp) {
    if (timestamp == null) return 'Data desconhecida';
    final dt = timestamp.toDate();
    return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')} às ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Histórico de Movimentações',
          style: GoogleFonts.montserrat(color: Colors.white, fontSize: 18),
        ),
        backgroundColor: Colors.indigo[900],
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: StreamBuilder<QuerySnapshot>(
        // Ordena pela data: O mais recente aparece no topo
        stream: FirebaseFirestore.instance
            .collection('historico')
            .orderBy('data', descending: true)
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
                  Icon(Icons.history, size: 80, color: Colors.grey[300]),
                  const SizedBox(height: 16),
                  Text(
                    'Nenhuma movimentação registrada.',
                    style: TextStyle(color: Colors.grey[600]),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final dados = docs[index].data() as Map<String, dynamic>;

              final String acao = dados['acao'] ?? '---';
              final String produto = dados['produto'] ?? 'Produto deletado';
              final int qtd = dados['qtd'] ?? 0;
              final String usuario = dados['usuario'] ?? 'Desconhecido';
              final Timestamp? data = dados['data'];

              // Define ícone e cor baseado na ação
              IconData icone;
              Color cor;
              if (acao == 'ENTRADA') {
                icone = Icons.arrow_upward;
                cor = Colors.green;
              } else if (acao == 'SAIDA') {
                icone = Icons.arrow_downward;
                cor = Colors.indigo;
              } else {
                // LIXEIRA
                icone = Icons.delete_forever;
                cor = Colors.red;
              }

              return Card(
                elevation: 1,
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: cor.withOpacity(0.1),
                    child: Icon(icone, color: cor, size: 20),
                  ),
                  title: Text(
                    '$acao: $produto',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 4),
                      Text(
                        '👤 $usuario',
                        style: TextStyle(fontSize: 12, color: Colors.grey[700]),
                      ),
                      Text(
                        '🕒 ${_formatarData(data)}',
                        style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                      ),
                    ],
                  ),
                  trailing: Text(
                    '$qtd un',
                    style: GoogleFonts.roboto(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: cor,
                    ),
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

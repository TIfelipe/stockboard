import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart'; // Importante para checar o login
import 'firebase_config.dart';
import 'views/auth/login_screen.dart';
import 'views/home/home_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const StockBoardApp());
}

class StockBoardApp extends StatelessWidget {
  const StockBoardApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'StockBoard',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
        textTheme: GoogleFonts.robotoTextTheme(),
      ),
      // O "PORTEIRO" DO SISTEMA:
      // StreamBuilder fica ouvindo: "Tem usuário logado?"
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          // Se estiver carregando a conexão, mostra uma rodinha
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          // Se tem dados (usuário logado), vai para o Estoque
          if (snapshot.hasData) {
            return const HomeScreen();
          }

          // Se não tem ninguém, vai para o Login
          return const LoginScreen();
        },
      ),
    );
  }
}

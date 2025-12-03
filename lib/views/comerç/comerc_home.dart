import 'package:flutter/material.dart';
import 'package:somlocal/views/auth/login_view.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Hola App',
      theme: ThemeData(
        primarySwatch: Colors.blue,
      ),
      home: const ComercHomeView(),
    );
  }
}

// Una pantalla simple que només mostra "hola" al centre.
class ComercHomeView extends StatelessWidget {
  const ComercHomeView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pantalla Hola'),
        centerTitle: true,
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              'hola comerç',
              style: TextStyle(fontSize: 36),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (context) => const LoginView()),
                );
              },
              child: const Text('Torna a Login'),
            ),
          ],
        ),
      ),
    );
  }
}

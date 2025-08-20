import 'package:flutter/material.dart';
import 'package:pocketbase/pocketbase.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'KeyCash - Test PocketBase',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.green),
        useMaterial3: true,
      ),
      home: const PocketBaseTestPage(),
    );
  }
}

class PocketBaseTestPage extends StatefulWidget {
  const PocketBaseTestPage({super.key});

  @override
  State<PocketBaseTestPage> createState() => _PocketBaseTestPageState();
}

class _PocketBaseTestPageState extends State<PocketBaseTestPage> {
  late PocketBase pb;
  String connectionStatus = "No probado";
  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    // Inicializar PocketBase con tu URL
    pb = PocketBase('http://100.65.237.63:8090');
  }

  Future<void> testConnection() async {
    setState(() {
      isLoading = true;
      connectionStatus = "Probando conexión...";
    });

    try {
      // Intentar obtener información del servidor
      final health = await pb.health.check();

      setState(() {
        connectionStatus = "✅ Conexión exitosa!\nCódigo: ${health.code}\nMensaje: ${health.message}";
        isLoading = false;
      });
    } catch (e) {
      setState(() {
        connectionStatus = "❌ Error de conexión:\n$e";
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: const Text('KeyCash - Test PocketBase'),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.account_balance_wallet,
                size: 80,
                color: Colors.green,
              ),
              const SizedBox(height: 20),
              const Text(
                'KeyCash',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Prueba de conexión con PocketBase',
                style: TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 40),

              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  children: [
                    const Text(
                      'URL del servidor:',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    const Text('http://100.65.237.63:8090'),
                    const SizedBox(height: 20),
                    const Text(
                      'Estado de conexión:',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      connectionStatus,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: connectionStatus.contains('✅')
                            ? Colors.green
                            : connectionStatus.contains('❌')
                            ? Colors.red
                            : Colors.orange,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 40),

              ElevatedButton(
                onPressed: isLoading ? null : testConnection,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 15),
                ),
                child: isLoading
                    ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
                    : const Text('Probar Conexión'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
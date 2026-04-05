import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MiQRScreen extends StatefulWidget {
  const MiQRScreen({super.key});

  @override
  _MiQRScreenState createState() => _MiQRScreenState();
}

class _MiQRScreenState extends State<MiQRScreen> {
  String? numeroDocumento;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadUserId();
  }

  Future<void> _loadUserId() async {
    final prefs = await SharedPreferences.getInstance();
    final String? documento = prefs.getString('documento');

    if (documento != null) {
      setState(() {
        numeroDocumento = documento;
        isLoading = false;
      });
    } else {
      setState(() {
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // appBar: AppBar(title: const Text('Mi QR de Asistencia')),
      appBar: PreferredSize(
            preferredSize:
                const Size.fromHeight(37.0), // Adjust height as needed
            child: AppBar(
              elevation: 0, // Quitar sombra
              backgroundColor:
                  const Color(0xFF010066), // FF es la opacidad al 100%
              iconTheme: const IconThemeData(
                  color: Colors.white), // Aquí se cambia a blanco
              //icon
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: 16.0),
                  child: Image.asset(
                    'assets/img/modelo.jpg', // Ruta de la imagen en assets
                    height: 100, // Ajusta el tamaño de la imagen
                    width: 180,
                  ),
                ),
              ],
            ),
          ),
      body: Center(
        child: isLoading
            ? const CircularProgressIndicator()
            : numeroDocumento == null
                ? const Text('Error al obtener el ID del usuario')
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        'Escanea este código para registrar asistencia',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 16),
                      ),
                      const SizedBox(height: 20),
                      QrImageView(
                        data: numeroDocumento!,
                        size: 200,
                        backgroundColor: Colors.white,
                      ),
                      const SizedBox(height: 20),
                      Text(
                        'Documento: $numeroDocumento',
                        style: const TextStyle(fontSize: 16),
                      ),
                    ],
                  ),
      ),
    );
  }
}

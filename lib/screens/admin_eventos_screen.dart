import 'package:fitness/utils/customDrawer.dart';
import 'package:flutter/material.dart';
import '../widgets/admin_eventos_widget.dart';
import 'crear_evento_screen.dart';

class AdminEventosScreen extends StatefulWidget {
  const AdminEventosScreen({super.key});

  @override
  State<AdminEventosScreen> createState() => _AdminEventosScreenState();
}

class _AdminEventosScreenState extends State<AdminEventosScreen> {
  final GlobalKey<RefreshIndicatorState> _refreshIndicatorKey = GlobalKey<RefreshIndicatorState>();

  void _refreshEventos() {
    _refreshIndicatorKey.currentState?.show();
  }

  void _navigateToCrearEvento() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const CrearEventoScreen()),
    ).then((_) {
      _refreshEventos();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // appBar: AppBar(
      //   title: const Text('Administrar Eventos'),
      //   actions: [
      //     IconButton(
      //       icon: const Icon(Icons.add_circle_outline),
      //       onPressed: _navigateToCrearEvento,
      //       tooltip: 'Crear Evento',
      //     ),
      //   ],
      // ),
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
          drawer: const CustomDrawer(),
      body: RefreshIndicator(
        key: _refreshIndicatorKey,
        onRefresh: () async {
          setState(() {});
        },
        child: AdminEventosWidget(
          onEventoActualizado: _refreshEventos,
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _navigateToCrearEvento,
        tooltip: 'Crear Evento',
        child: const Icon(Icons.add),
      ),
    );
  }
}

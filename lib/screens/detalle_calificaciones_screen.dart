import 'dart:convert';
import 'package:fitness/auth/auth_service.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fitness/utils/config.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import 'package:intl/intl.dart';

class DetalleCalificacionesScreen extends StatefulWidget {
  // Parámetros recibidos directamente en el constructor
  final String actividadId;
  final String fecha;
  final double promedio;

  const DetalleCalificacionesScreen({
    super.key,
    required this.actividadId,
    required this.fecha,
    required this.promedio,
  });

  @override
  State<DetalleCalificacionesScreen> createState() => _DetalleCalificacionesScreenState();
}

class _DetalleCalificacionesScreenState extends State<DetalleCalificacionesScreen> {
  List<Map<String, dynamic>> _calificaciones = [];
  bool _isLoading = true;
  bool _hasError = false;
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    logger.d('DetalleCalificacionesScreen - initState');
    logger.d('ID de actividad recibido: ${widget.actividadId}');
    logger.d('Fecha: ${widget.fecha}');
    logger.d('Promedio: ${widget.promedio}');
    
    // Cargar calificaciones inmediatamente
    _fetchCalificaciones();
  }

  Future<void> _fetchCalificaciones() async {
    logger.d('Obteniendo calificaciones para actividad ID: ${widget.actividadId}');
    
    if (widget.actividadId.isEmpty) {
      setState(() {
        _hasError = true;
        _errorMessage = 'ID de actividad no válido';
        _isLoading = false;
      });
      return;
    }
    
    setState(() {
      _isLoading = true;
      _hasError = false;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');
      
      if (token == null || token.isEmpty) {
        logger.e('Error: Token no disponible');
        setState(() {
          _hasError = true;
          _errorMessage = 'No hay sesión activa. Por favor inicie sesión nuevamente.';
          _isLoading = false;
        });
        return;
      }

      final url = '${GlobalConfig.apiHost}/calificacion/actividad/${widget.actividadId}';
      logger.d('URL de la petición: $url');
      
      final response = await http.get(
        Uri.parse(url),
        headers: {'Authorization': 'Bearer $token'},
      );
      
      logger.d('Código de respuesta: ${response.statusCode}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        final Map<String, dynamic> responseData = json.decode(response.body);
        
        if (responseData.containsKey('data')) {
          final List<dynamic> data = responseData['data'];
          logger.d('Datos recibidos: ${data.length} calificaciones');
          
          setState(() {
            _calificaciones = List<Map<String, dynamic>>.from(data);
            _isLoading = false;
          });
        } else {
          logger.e('Error: La respuesta no contiene el campo "data"');
          setState(() {
            _hasError = true;
            _errorMessage = 'Formato de respuesta inválido';
            _isLoading = false;
          });
        }
      } else {
        logger.e('Error en la respuesta: ${response.statusCode}');
        setState(() {
          _hasError = true;
          _errorMessage = 'Error al obtener calificaciones: ${response.statusCode}';
          _isLoading = false;
        });
      }
    } catch (e) {
      logger.e('Excepción capturada: $e');
      setState(() {
        _hasError = true;
        _errorMessage = 'Error de conexión: $e';
        _isLoading = false;
      });
    }
  }

  String _formatDate(String dateString) {
    try {
      final date = DateTime.parse(dateString);
      return DateFormat('dd/MM/yyyy HH:mm').format(date);
    } catch (e) {
      return 'Fecha no disponible';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // appBar: AppBar(
      //   title: Text(
      //     'Detalle de Calificaciones',
      //     style: GoogleFonts.lato(
      //       fontWeight: FontWeight.bold,
      //     ),
      //   ),
      //   backgroundColor: const Color(0xFF010066),
      //   foregroundColor: Colors.white,
      //   actions: [
      //     // Botón para forzar recarga
      //     IconButton(
      //       icon: const Icon(Icons.refresh),
      //       onPressed: _fetchCalificaciones,
      //       tooltip: 'Recargar datos',
      //     ),
      //   ],
      // ),
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(37.0),
        child: AppBar(
          elevation: 0,
          backgroundColor: const Color(0xFF010066),
          iconTheme: const IconThemeData(color: Colors.white),
          title: const Text('Detalle de Calificaciones', style: TextStyle(color: Colors.white, fontSize: 16)),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 16.0),
              child: Image.asset(
                'assets/img/modelo.jpg',
                height: 100,
                width: 180,
              ),
            ),
          ],
        ),
      ),
      body: Stack(
        children: [
          // Fondo de pantalla
          Positioned.fill(
            child: Image.asset(
              'assets/img/fondo8.jpg',
              fit: BoxFit.cover,
            ),
          ),

          // Capa con degradado
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withOpacity(0.6),
                    Colors.black.withOpacity(0.2),
                  ],
                ),
              ),
            ),
          ),

          // Contenido principal
          RefreshIndicator(
            onRefresh: _fetchCalificaciones,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                // Resumen de la actividad
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Card(
                      elevation: 4,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.event,
                                  color: Colors.blueAccent,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Actividad del ${widget.fecha}',
                                    style: GoogleFonts.lato(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 18,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            
                            // Calificación promedio
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Column(
                                  children: [
                                    Text(
                                      'Calificación Promedio',
                                      style: GoogleFonts.lato(
                                        fontSize: 16,
                                        color: Colors.grey[700],
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Row(
                                      children: [
                                        RatingBarIndicator(
                                          rating: widget.promedio,
                                          itemBuilder: (context, _) => const Icon(
                                            Icons.star,
                                            color: Colors.amber,
                                          ),
                                          itemCount: 5,
                                          itemSize: 24.0,
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          widget.promedio.toStringAsFixed(1),
                                          style: GoogleFonts.lato(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 20,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            
                            // Mostrar ID de actividad para depuración
                            Padding(
                              padding: const EdgeInsets.only(top: 8.0),
                              child: Text(
                                'ID: ${widget.actividadId}',
                                style: GoogleFonts.lato(
                                  fontSize: 12,
                                  color: Colors.grey[500],
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                
                // Título de la sección de calificaciones
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                    child: Text(
                      'Calificaciones de Usuarios',
                      style: GoogleFonts.lato(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                
                // Lista de calificaciones
                _isLoading
                    ? const SliverFillRemaining(
                        hasScrollBody: false,
                        child: Center(
                          child: CircularProgressIndicator(color: Colors.white),
                        ),
                      )
                    : _hasError
                        ? SliverFillRemaining(
                            hasScrollBody: false,
                            child: Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(
                                    Icons.error_outline,
                                    color: Colors.white,
                                    size: 60,
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    'Error al cargar datos',
                                    style: GoogleFonts.lato(
                                      color: Colors.white,
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 32),
                                    child: Text(
                                      _errorMessage,
                                      style: GoogleFonts.lato(
                                        color: Colors.white70,
                                        fontSize: 14,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                  const SizedBox(height: 24),
                                  ElevatedButton.icon(
                                    onPressed: _fetchCalificaciones,
                                    icon: const Icon(Icons.refresh),
                                    label: const Text('Reintentar'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.white,
                                      foregroundColor: const Color(0xFF010066),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : _calificaciones.isEmpty
                            ? const SliverFillRemaining(
                                hasScrollBody: false,
                                child: Center(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.star_border,
                                        color: Colors.white,
                                        size: 60,
                                      ),
                                      SizedBox(height: 16),
                                      Text(
                                        'No hay calificaciones disponibles',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              )
                            : SliverPadding(
                                padding: const EdgeInsets.all(16.0),
                                sliver: SliverList(
                                  delegate: SliverChildBuilderDelegate(
                                    (context, index) {
                                      final calificacion = _calificaciones[index];
                                      final usuario = calificacion['usuario'] ?? {};
                                      final nombre = usuario['nombre'] ?? 'Usuario anónimo';
                                      final email = usuario['email'] ?? '';
                                      final comentario = calificacion['comentario'] ?? '';
                                      final puntuacion = double.tryParse(calificacion['calificacion'] ?? '0.0') ?? 0.0;
                                      final fecha = _formatDate(calificacion['fecha'] ?? '');
                                      
                                      return Padding(
                                        padding: const EdgeInsets.only(bottom: 12),
                                        child: _buildCalificacionCard(
                                          nombre,
                                          email,
                                          comentario,
                                          puntuacion,
                                          fecha,
                                        ),
                                      );
                                    },
                                    childCount: _calificaciones.length,
                                  ),
                                ),
                              ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCalificacionCard(
    String nombre,
    String email,
    String comentario,
    double puntuacion,
    String fecha,
  ) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Información del usuario
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: Colors.blue.shade100,
                  child: Text(
                    nombre.isNotEmpty ? nombre[0].toUpperCase() : '?',
                    style: TextStyle(
                      color: Colors.blue.shade800,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        nombre,
                        style: GoogleFonts.lato(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      if (email.isNotEmpty)
                        Text(
                          email,
                          style: GoogleFonts.lato(
                            color: Colors.grey[600],
                            fontSize: 14,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: 12),
            
            // Calificación
            Row(
              children: [
                RatingBarIndicator(
                  rating: puntuacion,
                  itemBuilder: (context, _) => const Icon(
                    Icons.star,
                    color: Colors.amber,
                  ),
                  itemCount: 5,
                  itemSize: 20.0,
                ),
                const SizedBox(width: 8),
                Text(
                  puntuacion.toStringAsFixed(1),
                  style: GoogleFonts.lato(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
            
            // Comentario si existe
            if (comentario.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: Text(
                    comentario,
                    style: GoogleFonts.lato(
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
            
            // Fecha de calificación
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Icon(
                    Icons.access_time,
                    size: 14,
                    color: Colors.grey[600],
                  ),
                  const SizedBox(width: 4),
                  Text(
                    fecha,
                    style: GoogleFonts.lato(
                      color: Colors.grey[600],
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

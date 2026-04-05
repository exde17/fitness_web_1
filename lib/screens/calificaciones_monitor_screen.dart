import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fitness/utils/config.dart';
import 'package:fitness/auth/auth_service.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import 'package:intl/intl.dart';

class CalificacionesMonitorScreen extends StatefulWidget {
  const CalificacionesMonitorScreen({super.key});

  @override
  State<CalificacionesMonitorScreen> createState() => _CalificacionesMonitorScreenState();
}

class _CalificacionesMonitorScreenState extends State<CalificacionesMonitorScreen> {
  bool _isLoading = true;
  bool _hasError = false;
  String _errorMessage = '';
  
  // Datos de calificaciones
  double _promedio = 0.0;
  int _totalCalificaciones = 0;
  int _actividadesCalificadas = 0;
  List<Map<String, dynamic>> _resumenActividades = [];

  @override
  void initState() {
    super.initState();
    _fetchCalificacionesMonitor();
  }

  Future<void> _fetchCalificacionesMonitor() async {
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

      const url = '${GlobalConfig.apiHost}/calificacion/monitor/ultimo-mes';
      logger.i('URL de la petición: $url');
      
      final response = await http.get(
        Uri.parse(url),
        headers: {'Authorization': 'Bearer $token'},
      );
      
      logger.i('Código de respuesta: ${response.statusCode}');
      
      if (response.statusCode == 200 || response.statusCode == 201) {
        final Map<String, dynamic> responseData = json.decode(response.body);
        logger.i('Respuesta: ${response.body}');
        
        if (responseData.containsKey('data')) {
          final data = responseData['data'];
          
          setState(() {
            _promedio = data['promedio']?.toDouble() ?? 0.0;
            _totalCalificaciones = data['totalCalificaciones'] ?? 0;
            _actividadesCalificadas = data['actividadesCalificadas'] ?? 0;
            
            if (data['resumenActividades'] != null) {
              _resumenActividades = List<Map<String, dynamic>>.from(
                data['resumenActividades'].map((item) => {
                  'id': item['id'] ?? '',
                  'descripcion': item['descripcion'] ?? '',
                  'fecha': item['fecha'] ?? '',
                  'totalCalificaciones': item['totalCalificaciones'] ?? 0,
                  'promedio': item['promedio']?.toDouble() ?? 0.0,
                  // Extraer información del parque
                  'parqueNombre': item['parque'] != null ? item['parque']['nombre'] ?? 'Sin ubicación' : 'Sin ubicación',
                  // Extraer información del tipo de actividad
                  'tipoActividadNombre': item['tipoActividad'] != null ? item['tipoActividad']['nombre'] ?? 'Sin tipo' : 'Sin tipo',
                })
              );
            } else {
              _resumenActividades = []; 
            }
            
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
      return DateFormat('dd/MM/yyyy').format(date);
    } catch (e) {
      logger.e('Error al formatear fecha: $e');
      return 'Fecha no disponible';
    }
  }

  @override
  Widget build(BuildContext context) {
    // Obtener dimensiones de la pantalla para diseño responsive
    final Size screenSize = MediaQuery.of(context).size;
    final double screenWidth = screenSize.width;
    
    return Scaffold(
      // appBar: AppBar(
      //   title: Text(
      //     'Mis Calificaciones',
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
      //       onPressed: _fetchCalificacionesMonitor,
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
          title: const Text('Mis Calificaciones', style: TextStyle(color: Colors.white, fontSize: 16)),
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
            onRefresh: _fetchCalificacionesMonitor,
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: Colors.white))
                : _hasError
                    ? Center(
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
                              onPressed: _fetchCalificacionesMonitor,
                              icon: const Icon(Icons.refresh),
                              label: const Text('Reintentar'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: const Color(0xFF010066),
                              ),
                            ),
                          ],
                        ),
                      )
                    : CustomScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        slivers: [
                          // Tarjeta de resumen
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
                                    crossAxisAlignment: CrossAxisAlignment.center,
                                    children: [
                                      Text(
                                        'Resumen del Último Mes',
                                        style: GoogleFonts.lato(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 18,
                                        ),
                                      ),
                                      const SizedBox(height: 24),
                                      
                                      // Calificación promedio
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
                                            mainAxisAlignment: MainAxisAlignment.center,
                                            children: [
                                              RatingBarIndicator(
                                                rating: _promedio,
                                                itemBuilder: (context, _) => const Icon(
                                                  Icons.star,
                                                  color: Colors.amber,
                                                ),
                                                itemCount: 5,
                                                itemSize: 28.0,
                                              ),
                                              const SizedBox(width: 8),
                                              Text(
                                                _promedio.toStringAsFixed(1),
                                                style: GoogleFonts.lato(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 24,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                      
                                      const SizedBox(height: 24),
                                      
                                      // Estadísticas adicionales
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                                        children: [
                                          _buildStatCard(
                                            'Actividades\nCalificadas',
                                            _actividadesCalificadas.toString(),
                                            Icons.event_note,
                                            Colors.blue,
                                          ),
                                          _buildStatCard(
                                            'Total de\nCalificaciones',
                                            _totalCalificaciones.toString(),
                                            Icons.star,
                                            Colors.amber,
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                          
                          // Título de la sección de actividades
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                              child: Text(
                                'Actividades Calificadas',
                                style: GoogleFonts.lato(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                          
                          // Lista de actividades
                          _resumenActividades.isEmpty
                              ? SliverFillRemaining(
                                  hasScrollBody: false,
                                  child: Center(
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        const Icon(
                                          Icons.star_border,
                                          color: Colors.white,
                                          size: 60,
                                        ),
                                        const SizedBox(height: 16),
                                        Text(
                                          'No tienes actividades calificadas',
                                          style: GoogleFonts.lato(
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
                                        final actividad = _resumenActividades[index];
                                        final id = actividad['id'] ?? '';
                                        final fecha = _formatDate(actividad['fecha'] ?? '');
                                        final descripcion = actividad['descripcion'] ?? 'Sin descripción';
                                        final promedio = actividad['promedio']?.toDouble() ?? 0.0;
                                        final totalCalificaciones = actividad['totalCalificaciones'] ?? 0;
                                        
                                        final parqueNombre = actividad['parqueNombre'] ?? 'Sin ubicación';
                                        final tipoActividadNombre = actividad['tipoActividadNombre'] ?? 'Sin tipo';
                                        
                                        return Padding(
                                          padding: const EdgeInsets.only(bottom: 12),
                                          child: _buildActividadCard(
                                            context,
                                            id,
                                            fecha,
                                            descripcion,
                                            promedio,
                                            totalCalificaciones,
                                            parqueNombre,
                                            tipoActividadNombre,
                                          ),
                                        );
                                      },
                                      childCount: _resumenActividades.length,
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

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Container(
      width: 140,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Icon(
            icon,
            color: color,
            size: 32,
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: GoogleFonts.lato(
              fontWeight: FontWeight.bold,
              fontSize: 24,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: GoogleFonts.lato(
              fontSize: 14,
              color: Colors.grey[700],
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildActividadCard(
    BuildContext context,
    String actividadId,
    String fecha,
    String descripcion,
    double promedio,
    int totalCalificaciones,
    String parqueNombre,
    String tipoActividadNombre,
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
              // Tipo de actividad como título principal
              Text(
                tipoActividadNombre,
                style: GoogleFonts.lato(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                  color: const Color(0xFF010066),
                ),
              ),
              const SizedBox(height: 12),
              
              // Fecha
              Row(
                children: [
                  const Icon(
                    Icons.event,
                    color: Colors.blueAccent,
                    size: 16,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    fecha,
                    style: GoogleFonts.lato(
                      fontSize: 14,
                      color: Colors.grey[700],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              
              // Parque
              Row(
                children: [
                  const Icon(
                    Icons.location_on,
                    color: Colors.redAccent,
                    size: 16,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    parqueNombre,
                    style: GoogleFonts.lato(
                      fontSize: 14,
                      color: Colors.grey[700],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              
              // Descripción si está disponible
              if (descripcion.isNotEmpty && descripcion != 'Sin descripción')
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Text(
                      descripcion,
                      style: GoogleFonts.lato(
                        fontSize: 14,
                        fontStyle: FontStyle.italic,
                        color: Colors.black87,
                      ),
                    ),
                  ),
                ),
              
              const Divider(),
              
              // Calificación promedio
              Row(
                children: [
                  RatingBarIndicator(
                    rating: promedio,
                    itemBuilder: (context, _) => const Icon(
                      Icons.star,
                      color: Colors.amber,
                    ),
                    itemCount: 5,
                    itemSize: 20.0,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    promedio.toStringAsFixed(1),
                    style: GoogleFonts.lato(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
              
              const SizedBox(height: 8),
              
              // Total de calificaciones
              Text(
                '$totalCalificaciones ${totalCalificaciones == 1 ? 'calificación' : 'calificaciones'}',
                style: GoogleFonts.lato(
                  color: Colors.grey[600],
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
    );
  }
}


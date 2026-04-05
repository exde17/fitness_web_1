import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fitness/utils/config.dart';
import 'package:intl/intl.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import 'package:fitness/screens/detalle_calificaciones_screen.dart';


class ActividadesCalificadasScreen extends StatefulWidget {
  const ActividadesCalificadasScreen({super.key});

  @override
  State<ActividadesCalificadasScreen> createState() => _ActividadesCalificadasScreenState();
}

class _ActividadesCalificadasScreenState extends State<ActividadesCalificadasScreen> {
  List<Map<String, dynamic>> _actividades = [];
  bool _isLoading = true;
  bool _hasError = false;
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    _fetchActividadesCalificadas();
  }

  Future<void> _fetchActividadesCalificadas() async {
    setState(() {
      _isLoading = true;
      _hasError = false;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');
      
      if (token == null) {
        setState(() {
          _hasError = true;
          _isLoading = false;
          _errorMessage = 'No se encontró token de autenticación';
        });
        return;
      }

      final response = await http.get(
        Uri.parse('${GlobalConfig.apiHost}/calificacion/promedios'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final Map<String, dynamic> responseData = json.decode(response.body);
        
        if (responseData.containsKey('data')) {
          setState(() {
            _actividades = List<Map<String, dynamic>>.from(responseData['data']);
            _isLoading = false;
          });
        } else {
          setState(() {
            _hasError = true;
            _errorMessage = 'Formato de respuesta inválido';
            _isLoading = false;
          });
        }
      } else {
        setState(() {
          _hasError = true;
          _errorMessage = 'Error al obtener actividades: ${response.statusCode}';
          _isLoading = false;
        });
      }
    } catch (e) {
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
      //     'Actividades Calificadas',
      //     style: GoogleFonts.lato(
      //       fontWeight: FontWeight.bold,
      //     ),
      //   ),
      //   backgroundColor: const Color(0xFF010066),
      //   foregroundColor: Colors.white,
      // ),
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(37.0),
        child: AppBar(
          elevation: 0,
          backgroundColor: const Color(0xFF010066),
          iconTheme: const IconThemeData(color: Colors.white),
          title: const Text('Actividades Calificadas', style: TextStyle(color: Colors.white, fontSize: 16)),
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
            onRefresh: _fetchActividadesCalificadas,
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
                              onPressed: _fetchActividadesCalificadas,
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
                    : _actividades.isEmpty
                        ? Center(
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
                                  'No hay actividades calificadas',
                                  style: GoogleFonts.lato(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          )
                        : ListView.builder(
                            padding: EdgeInsets.all(screenWidth * 0.04),
                            itemCount: _actividades.length,
                            itemBuilder: (context, index) {
                              final actividad = _actividades[index];
                              final String actividadId = actividad['actividadId'] ?? '';
                              final String descripcion = actividad['descripcionActividad'] ?? 'Sin descripción';
                              final String fecha = _formatDate(actividad['fechaActividad'] ?? '');
                              final double promedio = double.tryParse(actividad['promedio'] ?? '0.0') ?? 0.0;
                              final int totalCalificaciones = int.tryParse(actividad['totalCalificaciones'] ?? '0') ?? 0;
                              
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: _buildActividadCard(
                                  context,
                                  actividadId,
                                  fecha,
                                  descripcion,
                                  promedio,
                                  totalCalificaciones,
                                ),
                              );
                            },
                          ),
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
  ) {
    // Extraer información adicional si está disponible
    final Map<String, dynamic>? actividad = _actividades.firstWhere(
      (act) => act['actividadId'] == actividadId,
      orElse: () => <String, dynamic>{},
    );
    
    // Nuevos campos
    final String parqueNombre = actividad?['parque'] != null 
        ? actividad!['parque']['nombre'] ?? 'Sin ubicación' 
        : 'Sin ubicación';
    final String tipoActividad = actividad?['tipoActividad'] != null 
        ? actividad!['tipoActividad']['nombre'] ?? 'Sin tipo' 
        : 'Sin tipo';
    final String monitorNombre = actividad?['creador'] != null 
        ? actividad!['creador']['nombre'] ?? 'Sin monitor' 
        : 'Sin monitor';

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        onTap: () {
          // Imprimir para depuración
          print('Navegando a detalle con ID: $actividadId');
          
          // Usar push con MaterialPageRoute y pasar parámetros directamente
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => DetalleCalificacionesScreen(
                actividadId: actividadId,
                fecha: fecha,
                promedio: promedio,
              ),
            ),
          ).then((_) {
            // Opcional: Hacer algo cuando regrese de la pantalla de detalles
            print('Regresó de la pantalla de detalles');
            // Refrescar datos si es necesario
            _fetchActividadesCalificadas();
          });
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Tipo de actividad como título
              Text(
                tipoActividad,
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
                    Icons.calendar_today,
                    size: 16,
                    color: Colors.grey,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    fecha,
                    style: GoogleFonts.lato(
                      fontSize: 14,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              
              // Parque
              Row(
                children: [
                  const Icon(
                    Icons.location_on,
                    size: 16,
                    color: Colors.grey,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    parqueNombre,
                    style: GoogleFonts.lato(
                      fontSize: 14,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              
              // Monitor
              Row(
                children: [
                  const Icon(
                    Icons.person,
                    size: 16,
                    color: Colors.grey,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Monitor: $monitorNombre',
                    style: GoogleFonts.lato(
                      fontSize: 14,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              
              // Descripción si está disponible
              if (descripcion.isNotEmpty && descripcion != 'Sin descripción')
                Container(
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
                      color: Colors.black87,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
              
              const SizedBox(height: 12),
              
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
              
              // Total de calificaciones y botón para ver detalles
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '$totalCalificaciones ${totalCalificaciones == 1 ? 'calificación' : 'calificaciones'}',
                    style: GoogleFonts.lato(
                      color: Colors.grey[600],
                      fontSize: 14,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (context) => DetalleCalificacionesScreen(
                            actividadId: actividadId,
                            fecha: fecha,
                            promedio: promedio,
                          ),
                        ),
                      ).then((_) {
                        _fetchActividadesCalificadas();
                      });
                    },
                    icon: const Icon(
                      Icons.arrow_forward,
                      size: 16,
                    ),
                    label: const Text('Ver detalles'),
                    style: TextButton.styleFrom(
                      foregroundColor: const Color(0xFF010066),
                    ),
                  ),
                ],
              ),
              
              // ID para depuración (puedes quitar esto en producción)
              Padding(
                padding: const EdgeInsets.only(top: 4.0),
                child: Text(
                  'ID: $actividadId',
                  style: GoogleFonts.lato(
                    fontSize: 10,
                    color: Colors.grey[400],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

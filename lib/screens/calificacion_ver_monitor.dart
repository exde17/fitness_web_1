// Crear archivo: lib/screens/calificaciones_monitor_screen.dart

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import '../utils/config.dart';
import '../auth/auth_service.dart';
// import '../widgets/custom_drawer.dart';

class CalificacionesVerMonitorScreen extends StatefulWidget {
  const CalificacionesVerMonitorScreen({super.key});

  @override
  State<CalificacionesVerMonitorScreen> createState() => _CalificacionesVerMonitorScreenState();
}

class _CalificacionesVerMonitorScreenState extends State<CalificacionesVerMonitorScreen> {
  List<Map<String, dynamic>> _actividades = [];
  Map<String, Map<String, dynamic>> _promedios = {};
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _fetchActividadesMonitor();
  }

  Future<void> _fetchActividadesMonitor() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      final response = await http.get(
        Uri.parse('${GlobalConfig.apiHost}/actividades/monitor'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200) {
        final List<dynamic> actividadesData = json.decode(response.body);
        setState(() {
          _actividades = actividadesData.map((e) => Map<String, dynamic>.from(e)).toList();
        });
        
        // Obtener promedios para cada actividad
        await _fetchPromediosActividades();
        
        logger.d('Actividades del monitor cargadas: ${_actividades.length}');
      } else {
        _showError('Error al obtener actividades: ${response.body}');
      }
    } catch (e) {
      _showError('Error de conexión: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _fetchPromediosActividades() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    for (var actividad in _actividades) {
      try {
        final response = await http.get(
          Uri.parse('${GlobalConfig.apiHost}/calificacion/promedios/${actividad['id']}'),
          headers: {'Authorization': 'Bearer $token'},
        );

        if (response.statusCode == 200) {
          final data = json.decode(response.body);
          setState(() {
            _promedios[actividad['id']] = data['data'];
          });
        } else {
          logger.w('Error al obtener promedio para actividad ${actividad['id']}: ${response.body}');
        }
      } catch (e) {
        logger.e('Error al obtener promedio para actividad ${actividad['id']}: $e');
      }
    }
  }

  String _formatearFecha(String fecha) {
    try {
      final DateTime fechaDateTime = DateTime.parse(fecha);
      return DateFormat('dd/MM/yyyy').format(fechaDateTime);
    } catch (e) {
      return fecha;
    }
  }

  String _formatearHora(String hora) {
    try {
      final List<String> partes = hora.split(':');
      final int horas = int.parse(partes[0]);
      final int minutos = int.parse(partes[1]);
      final DateTime tiempo = DateTime(2000, 1, 1, horas, minutos);
      return DateFormat('h:mm a').format(tiempo);
    } catch (e) {
      return hora;
    }
  }

  Color _getColorCalificacion(double promedio) {
    if (promedio >= 4.5) return Colors.green;
    if (promedio >= 3.5) return Colors.orange;
    return Colors.red;
  }

  Widget _buildEstrellas(double promedio) {
    int estrellas = promedio.round();
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (index) {
        return Icon(
          index < estrellas ? Icons.star : Icons.star_border,
          color: Colors.amber,
          size: 16,
        );
      }),
    );
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }

  void _showSuccess(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(37.0),
        child: AppBar(
          elevation: 0,
          backgroundColor: const Color(0xFF010066),
          iconTheme: const IconThemeData(color: Colors.white),
          title: const Text(
            'Mis Calificaciones',
            style: TextStyle(color: Colors.white, fontSize: 16),
          ),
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
      // drawer: const CustomDrawer(),
      body: Stack(
        children: [
          // Fondo de pantalla
          Positioned.fill(
            child: Image.asset(
              'assets/img/fondo8.jpg',
              fit: BoxFit.cover,
            ),
          ),
          RefreshIndicator(
            onRefresh: _fetchActividadesMonitor,
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _actividades.isEmpty
                    ? const Center(
                        child: Text(
                          "No tienes actividades registradas",
                          style: TextStyle(fontSize: 16, color: Colors.grey),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _actividades.length,
                        itemBuilder: (context, index) {
                          final actividad = _actividades[index];
                          final promedio = _promedios[actividad['id']];
                          
                          return Card(
                            elevation: 4,
                            margin: const EdgeInsets.only(bottom: 16),
                            child: Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Header con información básica
                                  Row(
                                    children: [
                                      CircleAvatar(
                                        backgroundColor: actividad['estado'] 
                                            ? Colors.green 
                                            : Colors.grey,
                                        child: Icon(
                                          actividad['estado'] 
                                              ? Icons.fitness_center 
                                              : Icons.cancel,
                                          color: Colors.white,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              actividad['tipoActividad']['nombre'] ?? 'Sin tipo',
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 16,
                                              ),
                                            ),
                                            Text(
                                              actividad['parque']['nombre'] ?? 'Sin parque',
                                              style: const TextStyle(
                                                color: Colors.grey,
                                                fontSize: 14,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      // Badge de estado
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 8, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: actividad['estado'] 
                                              ? Colors.green 
                                              : Colors.red,
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        child: Text(
                                          actividad['estado'] ? 'ACTIVA' : 'CANCELADA',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  
                                  const SizedBox(height: 12),
                                  
                                  // Descripción
                                  if (actividad['descripcion'] != null && 
                                      actividad['descripcion'].isNotEmpty)
                                    Container(
                                      width: double.infinity,
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: Colors.grey.shade100,
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(color: Colors.grey.shade300),
                                      ),
                                      child: Text(
                                        actividad['descripcion'],
                                        style: const TextStyle(
                                          fontSize: 14,
                                          color: Colors.black87,
                                          fontStyle: FontStyle.italic,
                                        ),
                                      ),
                                    ),
                                  
                                  const SizedBox(height: 12),
                                  
                                  // Información de fecha y hora
                                  Row(
                                    children: [
                                      const Icon(Icons.calendar_today, 
                                          size: 16, color: Colors.grey),
                                      const SizedBox(width: 4),
                                      Text(
                                        _formatearFecha(actividad['fecha']),
                                        style: const TextStyle(fontSize: 14),
                                      ),
                                      const SizedBox(width: 16),
                                      const Icon(Icons.access_time, 
                                          size: 16, color: Colors.grey),
                                      const SizedBox(width: 4),
                                      Text(
                                        _formatearHora(actividad['hora']),
                                        style: const TextStyle(fontSize: 14),
                                      ),
                                    ],
                                  ),
                                  
                                  const SizedBox(height: 12),
                                  
                                  // Sección de calificaciones
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: Colors.blue[50],
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(color: Colors.blue[200]!),
                                    ),
                                    child: promedio != null
                                        ? Column(
                                            children: [
                                              Row(
                                                children: [
                                                  const Icon(Icons.star, 
                                                      color: Colors.amber, size: 20),
                                                  const SizedBox(width: 8),
                                                  const Text(
                                                    'Calificación Promedio:',
                                                    style: TextStyle(
                                                      fontWeight: FontWeight.bold,
                                                      fontSize: 14,
                                                    ),
                                                  ),
                                                  const Spacer(),
                                                  Container(
                                                    padding: const EdgeInsets.symmetric(
                                                        horizontal: 8, vertical: 4),
                                                    decoration: BoxDecoration(
                                                      color: _getColorCalificacion(
                                                          double.parse(promedio['promedio'])),
                                                      borderRadius: BorderRadius.circular(12),
                                                    ),
                                                    child: Text(
                                                      promedio['promedio'],
                                                      style: const TextStyle(
                                                        color: Colors.white,
                                                        fontWeight: FontWeight.bold,
                                                        fontSize: 14,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(height: 8),
                                              Row(
                                                children: [
                                                  _buildEstrellas(
                                                      double.parse(promedio['promedio'])),
                                                  const Spacer(),
                                                  Text(
                                                    '${promedio['totalCalificaciones']} calificaciones',
                                                    style: const TextStyle(
                                                      fontSize: 12,
                                                      color: Colors.grey,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ],
                                          )
                                        : const Row(
                                            children: [
                                              Icon(Icons.info_outline, 
                                                  color: Colors.grey, size: 16),
                                              SizedBox(width: 8),
                                              Text(
                                                'Aún no hay calificaciones',
                                                style: TextStyle(
                                                  color: Colors.grey,
                                                  fontSize: 14,
                                                  fontStyle: FontStyle.italic,
                                                ),
                                              ),
                                            ],
                                          ),
                                  ),
                                  
                                  // Mostrar si el check de asistencia está habilitado
                                  if (actividad['checkAsistencia'] == true)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 8),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 8, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: Colors.green[100],
                                          borderRadius: BorderRadius.circular(4),
                                          border: Border.all(color: Colors.green[300]!),
                                        ),
                                        child: const Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(Icons.check_circle, 
                                                color: Colors.green, size: 16),
                                            SizedBox(width: 4),
                                            Text(
                                              'Control de asistencia activo',
                                              style: TextStyle(
                                                color: Colors.green,
                                                fontSize: 12,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
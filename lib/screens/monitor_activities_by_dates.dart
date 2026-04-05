import 'dart:convert';
import 'package:fitness/utils/customDrawer.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fitness/utils/config.dart';
import 'package:intl/intl.dart';
import 'package:logger/logger.dart';

class MonitorActivitiesByDatesScreen extends StatefulWidget {
  const MonitorActivitiesByDatesScreen({super.key});

  @override
  State<MonitorActivitiesByDatesScreen> createState() => _MonitorActivitiesByDatesScreenState();
}

class _MonitorActivitiesByDatesScreenState extends State<MonitorActivitiesByDatesScreen> {
  List<Map<String, dynamic>> _actividades = [];
  bool _isLoading = false;
  bool _hasError = false;
  String _errorMessage = '';
  
  // Mapa para almacenar el número de asistentes por actividad
  Map<String, int> _asistentesMap = {};
  
  // Logger para registrar errores
  final logger = Logger();
  
  // Fechas por defecto (último mes)
  DateTime _fechaInicio = DateTime.now().subtract(const Duration(days: 30));
  DateTime _fechaFin = DateTime.now();
  
  final TextEditingController _fechaInicioController = TextEditingController();
  final TextEditingController _fechaFinController = TextEditingController();
  
  @override
  void initState() {
    super.initState();
    _fechaInicioController.text = DateFormat('yyyy-MM-dd').format(_fechaInicio);
    _fechaFinController.text = DateFormat('yyyy-MM-dd').format(_fechaFin);
    _fetchActividades();
  }
  
  @override
  void dispose() {
    _fechaInicioController.dispose();
    _fechaFinController.dispose();
    super.dispose();
  }

  Future<void> _selectDate(BuildContext context, bool isStartDate) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: isStartDate ? _fechaInicio : _fechaFin,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    
    if (picked != null) {
      setState(() {
        if (isStartDate) {
          _fechaInicio = picked;
          _fechaInicioController.text = DateFormat('yyyy-MM-dd').format(_fechaInicio);
        } else {
          _fechaFin = picked;
          _fechaFinController.text = DateFormat('yyyy-MM-dd').format(_fechaFin);
        }
      });
    }
  }

  // Función para obtener el número de asistentes de una actividad
  Future<void> _fetchAsistentes(String actividadId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      if (token == null) {
        logger.e('No se encontró token para obtener asistentes');
        return;
      }

      final response = await http.get(
        Uri.parse('${GlobalConfig.apiHost}/asistencia/numActividad/$actividadId'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = json.decode(response.body);
        final numAsistentes = data['numAsitencia'] ?? 0;
        
        // Actualizar el mapa de asistentes y el estado
        if (mounted) {
          setState(() {
            _asistentesMap[actividadId] = numAsistentes;
          });
        }
      } else {
        logger.e('Error al obtener asistentes: ${response.statusCode}');
      }
    } catch (e) {
      logger.e('Error de conexión al obtener asistentes: $e');
    }
  }

  // Función para obtener asistentes de todas las actividades
  Future<void> _fetchAllAsistentes() async {
    for (var actividad in _actividades) {
      if (actividad['id'] != null) {
        await _fetchAsistentes(actividad['id'].toString());
      }
    }
  }

  // Función para determinar si una actividad ya pasó
  bool _actividadPasada(String? fechaStr, String? horaStr) {
    if (fechaStr == null || horaStr == null) return false;
    
    try {
      // Combinar fecha y hora
      final partesFecha = fechaStr.split('-');
      final partesHora = horaStr.split(':');
      
      if (partesFecha.length < 3 || partesHora.length < 2) return false;
      
      final fechaActividad = DateTime(
        int.parse(partesFecha[0]),
        int.parse(partesFecha[1]),
        int.parse(partesFecha[2]),
        int.parse(partesHora[0]),
        int.parse(partesHora[1]),
      );
      
      return fechaActividad.isBefore(DateTime.now());
    } catch (e) {
      logger.e('Error al determinar si la actividad pasó: $e');
      return false;
    }
  }
  
  // Función para formatear la hora en formato AM/PM
  String _formatearHoraAmPm(String hora24) {
    try {
      final partes = hora24.split(':');
      if (partes.length >= 2) {
        int hour = int.parse(partes[0]);
        int minute = int.parse(partes[1]);
        final ampm = hour >= 12 ? 'PM' : 'AM';
        final hour12 = hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour);
        return '${hour12.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')} $ampm';
      }
      return hora24;
    } catch (e) {
      logger.e('Error al formatear hora: $e');
      return hora24;
    }
  }

  Future<void> _fetchActividades() async {
    setState(() {
      _isLoading = true;
      _hasError = false;
      _asistentesMap = {}; // Limpiar mapa de asistentes al cargar nuevas actividades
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
        Uri.parse('${GlobalConfig.apiHost}/actividades/monitor-por-fechas?fechaInicio=${_fechaInicioController.text}&fechaFin=${_fechaFinController.text}'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final List<dynamic> data = json.decode(response.body);
        
        setState(() {
          _actividades = data.map((item) => Map<String, dynamic>.from(item)).toList();
          _isLoading = false;
        });
        
        // Obtener el número de asistentes para cada actividad
        _fetchAllAsistentes();
      } else {
        setState(() {
          _hasError = true;
          _isLoading = false;
          _errorMessage = 'Error al cargar actividades: ${response.statusCode}';
        });
      }
    } catch (e) {
      setState(() {
        _hasError = true;
        _isLoading = false;
        _errorMessage = 'Error de conexión: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // appBar: AppBar(
      //   title: const Text('Mis Actividades'),
      //   backgroundColor: const Color(0xFF010066),
      //   foregroundColor: Colors.white,
      // ),
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(37.0),
        child: AppBar(
          elevation: 0,
          backgroundColor: const Color(0xFF010066),
          iconTheme: const IconThemeData(color: Colors.white),
          title: const Text('Mis Actividades', style: TextStyle(color: Colors.white, fontSize: 16)),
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
      drawer: const CustomDrawer(),
      body: Column(
        children: [
          // Filtros de fecha
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.grey[100],
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Filtrar por fechas',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _fechaInicioController,
                        decoration: const InputDecoration(
                          labelText: 'Fecha inicio',
                          border: OutlineInputBorder(),
                          suffixIcon: Icon(Icons.calendar_today),
                          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        ),
                        readOnly: true,
                        onTap: () => _selectDate(context, true),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _fechaFinController,
                        decoration: const InputDecoration(
                          labelText: 'Fecha fin',
                          border: OutlineInputBorder(),
                          suffixIcon: Icon(Icons.calendar_today),
                          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        ),
                        readOnly: true,
                        onTap: () => _selectDate(context, false),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _fetchActividades,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF010066),
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('Buscar'),
                  ),
                ),
              ],
            ),
          ),
          
          // Lista de actividades
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _hasError
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.error_outline, color: Colors.red, size: 48),
                            const SizedBox(height: 16),
                            Text(_errorMessage),
                            const SizedBox(height: 16),
                            ElevatedButton(
                              onPressed: _fetchActividades,
                              child: const Text('Reintentar'),
                            ),
                          ],
                        ),
                      )
                    : _actividades.isEmpty
                        ? const Center(child: Text('No se encontraron actividades en este rango de fechas'))
                        : ListView.builder(
                            itemCount: _actividades.length,
                            itemBuilder: (context, index) {
                              final actividad = _actividades[index];
                              final String actividadId = actividad['id']?.toString() ?? '';
                              
                              // Extraer datos de forma segura
                              final String tipoActividad = actividad['tipoActividad'] is Map 
                                  ? actividad['tipoActividad']['nombre'] ?? 'Sin nombre'
                                  : 'Sin nombre';
                                  
                              final String parqueNombre = actividad['parque'] is Map
                                  ? actividad['parque']['nombre'] ?? 'Sin ubicación'
                                  : 'Sin ubicación';
                                  
                              final bool isCancelled = actividad['estado'] == false;
                              final String motivoCancelado = actividad['motivoCancelado'] ?? '';
                              
                              // Obtener la descripción
                              final String descripcion = actividad['descripcion'] ?? '';
                              
                              // Formatear fecha y hora
                              final String fecha = actividad['fecha'] ?? 'Fecha no disponible';
                              final String hora = actividad['hora'] ?? 'Hora no disponible';
                              
                              // Verificar si la actividad ya pasó
                              final bool esPasada = _actividadPasada(actividad['fecha'], actividad['hora']);
                              
                              // Obtener número de asistentes
                              final int numAsistentes = _asistentesMap[actividadId] ?? 0;
                              
                              // Determinar si la actividad está pendiente (pasó pero sin asistentes)
                              final bool esPendiente = esPasada && numAsistentes == 0 && !isCancelled;
                              
                              // Determinar si la actividad está realizada (pasó y tiene asistentes)
                              final bool esRealizada = esPasada && numAsistentes > 0 && !isCancelled;
                              
                              return Card(
                                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                // Color de fondo gris si está cancelada
                                color: isCancelled ? Colors.grey[100] : null,
                                // Borde rojo si está cancelada, naranja si está pendiente, verde si ya pasó y tiene asistentes
                                shape: isCancelled 
                                    ? RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(4),
                                        side: const BorderSide(color: Colors.red, width: 1),
                                      )
                                    : esPendiente
                                        ? RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(4),
                                            side: const BorderSide(color: Colors.orange, width: 1),
                                          )
                                        : esRealizada
                                            ? RoundedRectangleBorder(
                                                borderRadius: BorderRadius.circular(4),
                                                side: BorderSide(color: Colors.green.shade700, width: 1),
                                              )
                                            : null,
                                child: Padding(
                                  padding: const EdgeInsets.all(12.0),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      // Título y estado
                                      Row(
                                        children: [
                                          Icon(
                                            isCancelled 
                                                ? Icons.cancel 
                                                : esPendiente
                                                    ? Icons.pending
                                                    : esRealizada 
                                                        ? Icons.check_circle 
                                                        : Icons.event,
                                            color: isCancelled 
                                                ? Colors.red 
                                                : esPendiente
                                                    ? Colors.orange
                                                    : esRealizada 
                                                        ? Colors.green.shade700 
                                                        : Colors.blue,
                                            size: 24,
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              tipoActividad,
                                              style: TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 16,
                                                decoration: isCancelled ? TextDecoration.lineThrough : null,
                                                color: isCancelled 
                                                    ? Colors.red 
                                                    : esPendiente
                                                        ? Colors.orange
                                                        : esRealizada 
                                                            ? Colors.green.shade700 
                                                            : null,
                                              ),
                                            ),
                                          ),
                                          if (isCancelled)
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                              decoration: BoxDecoration(
                                                color: Colors.red,
                                                borderRadius: BorderRadius.circular(4),
                                              ),
                                              child: const Text(
                                                'CANCELADA',
                                                style: TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                          if (esPendiente)
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                              decoration: BoxDecoration(
                                                color: Colors.orange,
                                                borderRadius: BorderRadius.circular(4),
                                              ),
                                              child: const Text(
                                                'PENDIENTE',
                                                style: TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                          if (esRealizada)
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                              decoration: BoxDecoration(
                                                color: Colors.green.shade700,
                                                borderRadius: BorderRadius.circular(4),
                                              ),
                                              child: const Text(
                                                'REALIZADA',
                                                style: TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                      
                                      // Descripción
                                      if (descripcion.isNotEmpty)
                                        Padding(
                                          padding: const EdgeInsets.only(top: 8, left: 32),
                                          child: Container(
                                            width: double.infinity,
                                            padding: const EdgeInsets.all(8),
                                            decoration: BoxDecoration(
                                              color: Colors.grey.shade50,
                                              borderRadius: BorderRadius.circular(4),
                                              border: Border.all(color: Colors.grey.shade300),
                                            ),
                                            child: Text(
                                              descripcion,
                                              style: TextStyle(
                                                fontSize: 14,
                                                fontStyle: FontStyle.italic,
                                                color: isCancelled ? Colors.grey[600] : Colors.black87,
                                              ),
                                            ),
                                          ),
                                        ),
                                      
                                      // Detalles
                                      Padding(
                                        padding: const EdgeInsets.only(top: 8, left: 32),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              '📅 Fecha: $fecha',
                                              style: TextStyle(
                                                color: isCancelled ? Colors.grey[700] : Colors.black87,
                                              ),
                                            ),
                                            Text(
                                              '🕒 Hora: ${_formatearHoraAmPm(hora)}',
                                              style: TextStyle(
                                                color: isCancelled ? Colors.grey[700] : Colors.black87,
                                              ),
                                            ),
                                            Text(
                                              '📍 Parque: $parqueNombre',
                                              style: TextStyle(
                                                color: isCancelled ? Colors.grey[700] : Colors.black87,
                                              ),
                                            ),
                                            // Mostrar número de asistentes para actividades realizadas
                                            if (esRealizada)
                                              Row(
                                                children: [
                                                  const Icon(Icons.people, size: 16, color: Colors.green),
                                                  const SizedBox(width: 4),
                                                  Text(
                                                    'Asistentes: $numAsistentes',
                                                    style: TextStyle(
                                                      color: Colors.green.shade700,
                                                      fontWeight: FontWeight.bold,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            // Mostrar mensaje de pendiente para actividades pendientes
                                            if (esPendiente)
                                              Row(
                                                children: [
                                                  const Icon(Icons.warning, size: 16, color: Colors.orange),
                                                  const SizedBox(width: 4),
                                                  Text(
                                                    'Asistencia pendiente de registro',
                                                    style: const TextStyle(
                                                      color: Colors.orange,
                                                      fontWeight: FontWeight.bold,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                          ],
                                        ),
                                      ),
                                      
                                      // Motivo de cancelación
                                      if (isCancelled && motivoCancelado.isNotEmpty)
                                        Padding(
                                          padding: const EdgeInsets.only(top: 8, left: 32),
                                          child: Container(
                                            width: double.infinity,
                                            padding: const EdgeInsets.all(8),
                                            decoration: BoxDecoration(
                                              color: Colors.red.shade50,
                                              borderRadius: BorderRadius.circular(4),
                                              border: Border.all(color: Colors.red.shade200),
                                            ),
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                const Text(
                                                  'Motivo de cancelación:',
                                                  style: TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                    color: Colors.red,
                                                  ),
                                                ),
                                                const SizedBox(height: 4),
                                                Text(
                                                  motivoCancelado,
                                                  style: const TextStyle(
                                                    color: Colors.red,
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

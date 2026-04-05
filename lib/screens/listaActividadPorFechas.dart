import 'dart:convert';
import 'package:fitness/auth/auth_service.dart';
import 'package:fitness/screens/listaActividad.dart';
import 'package:fitness/utils/config.dart';
import 'package:flutter/material.dart' hide DatePickerTheme;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
// import 'package:intl/intl.dart';
import 'package:flutter_datetime_picker_plus/flutter_datetime_picker_plus.dart' as custom_picker;

class ActividadesPorFechasScreen extends StatefulWidget {
  const ActividadesPorFechasScreen({super.key});

  @override
  State<ActividadesPorFechasScreen> createState() => _ActividadesPorFechasScreenState();
}

class _ActividadesPorFechasScreenState extends State<ActividadesPorFechasScreen> {
  List<Map<String, dynamic>> _actividades = [];
  bool _isLoading = false;
  DateTime? _fechaInicio;
  DateTime? _fechaFin;
  bool _primeraVez = true;

  @override
  void initState() {
    super.initState();
    // No llamamos a _fetchActividadesPorFechas() automáticamente
    // Esperamos a que el usuario seleccione fechas
  }

  Future<void> _fetchActividadesPorFechas() async {
    if (_fechaInicio == null || _fechaFin == null) {
      _showError('Por favor, seleccione un rango de fechas.');
      return;
    }

    setState(() => _isLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      final response = await http.get(
        Uri.parse('${GlobalConfig.apiHost}/actividades/por-fechas?fechaInicio=${_fechaInicio!.toIso8601String().split('T').first}&fechaFin=${_fechaFin!.toIso8601String().split('T').first}'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final List<dynamic> responseData = json.decode(response.body);
        final List<Map<String, dynamic>> actividades = responseData.map((item) => Map<String, dynamic>.from(item)).toList();

        logger.d('Actividades obtenidas: $actividades');

        setState(() {
          _actividades = actividades;
          _primeraVez = false;
        });
      } else {
        _showError('Error al obtener actividades: ${response.body}');
      }
    } catch (e) {
      _showError('Error de conexión: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _showError(String error) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(error), backgroundColor: Colors.red),
    );
  }

  // Método para seleccionar rango de fechas usando flutter_datetime_picker_plus
  Future<void> _selectDateRange(BuildContext context) async {
    // Primero seleccionamos la fecha de inicio
    custom_picker.DatePicker.showDatePicker(
      context,
      showTitleActions: true,
      minTime: DateTime(2020),
      maxTime: DateTime(2030),
      currentTime: _fechaInicio ?? DateTime.now(),
      locale: custom_picker.LocaleType.es,
      onConfirm: (fechaInicio) {
        // Guardamos la fecha de inicio
        setState(() {
          _fechaInicio = fechaInicio;
        });
        
        // Luego seleccionamos la fecha de fin
        custom_picker.DatePicker.showDatePicker(
          context,
          showTitleActions: true,
          minTime: fechaInicio, // La fecha mínima es la fecha de inicio
          maxTime: DateTime(2030),
          currentTime: _fechaFin ?? fechaInicio.add(const Duration(days: 7)),
          locale: custom_picker.LocaleType.es,
          onConfirm: (fechaFin) {
            setState(() {
              _fechaFin = fechaFin;
            });
            // Una vez que tenemos ambas fechas, buscamos las actividades
            _fetchActividadesPorFechas();
          },
        );
      },
    );
  }

  // Método usando flutter_datetime_picker_plus
  Future<void> _selectSingleDate(BuildContext context) async {
    custom_picker.DatePicker.showDatePicker(
      context,
      showTitleActions: true,
      minTime: DateTime(2020),
      maxTime: DateTime(2030),
      locale: custom_picker.LocaleType.es,
      onConfirm: (date) {
        setState(() {
          _fechaInicio = date;
          _fechaFin = date.add(const Duration(days: 1));
        });
        _fetchActividadesPorFechas();
      },
    );
  }

  String _formatDate(DateTime date) {
    return "${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}";
  }
  
  // Método para formatear la hora en formato AM/PM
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
  
  // Método para obtener el nombre del monitor de forma segura
  String _getNombreMonitor(Map<String, dynamic> actividad) {
    try {
      if (actividad['user'] != null && 
          actividad['user']['datosGenerales'] != null && 
          actividad['user']['datosGenerales'] is List && 
          actividad['user']['datosGenerales'].isNotEmpty) {
        return actividad['user']['datosGenerales'][0]['name'] ?? 'Sin nombre';
      }
      return 'Sin nombre';
    } catch (e) {
      logger.e('Error al obtener nombre del monitor: $e');
      return 'Sin nombre';
    }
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
          title: const Text('Actividades por Fechas', 
            style: TextStyle(color: Colors.white, fontSize: 16)),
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
          Positioned.fill(
            child: Image.asset(
              'assets/img/fondo8.jpg',
              fit: BoxFit.cover,
            ),
          ),
          Column(
            children: [
              // Panel de selección de fechas
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.9),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Seleccione un rango de fechas para ver las actividades:",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: InkWell(
                            onTap: () => _selectDateRange(context),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                              decoration: BoxDecoration(
                                border: Border.all(color: Colors.blue),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.date_range, color: Colors.blue),
                                  const SizedBox(width: 8),
                                  Text(
                                    "Rango de fechas",
                                    style: TextStyle(
                                      color: Colors.blue[700],
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: InkWell(
                            onTap: () => _selectSingleDate(context),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                              decoration: BoxDecoration(
                                border: Border.all(color: Colors.green),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.calendar_today, color: Colors.green),
                                  const SizedBox(width: 8),
                                  Text(
                                    "Día específico",
                                    style: TextStyle(
                                      color: Colors.green[700],
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (_fechaInicio != null && _fechaFin != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.blue.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.info_outline, color: Colors.blue, size: 20),
                              const SizedBox(width: 8),
                              Text(
                                "Periodo seleccionado: ${_formatDate(_fechaInicio!)} - ${_formatDate(_fechaFin!)}",
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              
              // Contenido principal
              Expanded(
                child: _isLoading
                    ? const Center(
                        child: CircularProgressIndicator(),
                      )
                    : _primeraVez
                        ? Center(
                            child: Container(
                              padding: const EdgeInsets.all(20),
                              margin: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.8),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.calendar_month,
                                    size: 60,
                                    color: Colors.blue,
                                  ),
                                  SizedBox(height: 16),
                                  Text(
                                    "Bienvenido a Actividades por Fechas",
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                  SizedBox(height: 12),
                                  Text(
                                    "Para ver las actividades, seleccione un rango de fechas o un día específico usando los botones de arriba.",
                                    style: TextStyle(fontSize: 16),
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              ),
                            ),
                          )
                        : _actividades.isEmpty
                            ? Center(
                                child: Container(
                                  padding: const EdgeInsets.all(20),
                                  margin: const EdgeInsets.all(20),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.8),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.event_busy,
                                        size: 60,
                                        color: Colors.orange,
                                      ),
                                      const SizedBox(height: 16),
                                      const Text(
                                        "No hay actividades",
                                        style: TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 12),
                                      Text(
                                        "No se encontraron actividades para el periodo ${_formatDate(_fechaInicio!)} - ${_formatDate(_fechaFin!)}",
                                        style: const TextStyle(fontSize: 16),
                                        textAlign: TextAlign.center,
                                      ),
                                      const SizedBox(height: 16),
                                      ElevatedButton(
                                        onPressed: () => _selectDateRange(context),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: Colors.blue,
                                        ),
                                        child: const Text("Seleccionar otras fechas"),
                                      ),
                                    ],
                                  ),
                                ),
                              )
                            : ListView.builder(
                                padding: const EdgeInsets.all(16),
                                itemCount: _actividades.length,
                                itemBuilder: (context, index) {
                                  final actividad = _actividades[index];
                                  
                                  // Obtener datos de forma segura
                                  final nombre = actividad['tipoActividad'] is Map 
                                      ? actividad['tipoActividad']['nombre'] ?? 'Sin nombre'
                                      : 'Sin nombre';
                                  final fecha = actividad['fecha'] ?? 'Fecha no especificada';
                                  final hora = actividad['hora'] ?? 'Hora no especificada';
                                  final parqueNombre = actividad['parque'] is Map 
                                      ? actividad['parque']['nombre'] ?? 'Parque no especificado'
                                      : 'Parque no especificado';
                                  
                                  // Obtener la descripción
                                  final descripcion = actividad['descripcion'] ?? '';
                                  
                                  // Obtener el nombre del monitor
                                  final monitorNombre = _getNombreMonitor(actividad);
                                  
                                  // Verificar si la actividad está cancelada
                                  final bool estaCancelada = actividad.containsKey('estado') && 
                                                          actividad['estado'] != null && 
                                                          actividad['estado'] == false;

                                  return Card(
                                    elevation: 4,
                                    margin: const EdgeInsets.only(bottom: 12),
                                    // Color de fondo gris si está cancelada
                                    color: estaCancelada ? Colors.grey[200] : Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      // Borde rojo si está cancelada
                                      side: estaCancelada 
                                          ? const BorderSide(color: Colors.red, width: 1.5) 
                                          : BorderSide.none,
                                    ),
                                    child: InkWell(
                                      onTap: () => _showActivityDetails(actividad),
                                      borderRadius: BorderRadius.circular(12),
                                      child: Padding(
                                        padding: const EdgeInsets.all(12.0),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                CircleAvatar(
                                                  backgroundColor: estaCancelada ? Colors.red : Colors.blue,
                                                  child: Icon(
                                                    estaCancelada ? Icons.cancel : Icons.event,
                                                    color: Colors.white
                                                  ),
                                                ),
                                                const SizedBox(width: 12),
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment: CrossAxisAlignment.start,
                                                    children: [
                                                      Text(
                                                        nombre,
                                                        style: TextStyle(
                                                          fontWeight: FontWeight.bold,
                                                          fontSize: 16,
                                                          // Texto tachado si está cancelada
                                                          decoration: estaCancelada 
                                                              ? TextDecoration.lineThrough 
                                                              : TextDecoration.none,
                                                          color: estaCancelada ? Colors.grey[700] : Colors.black,
                                                        ),
                                                      ),
                                                      // Mostrar etiqueta de cancelada
                                                      if (estaCancelada)
                                                        Container(
                                                          margin: const EdgeInsets.only(top: 4),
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
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ),
                                            
                                            // Mostrar descripción si existe
                                            if (descripcion.isNotEmpty)
                                              Padding(
                                                padding: const EdgeInsets.only(top: 8, left: 12),
                                                child: Container(
                                                  width: double.infinity,
                                                  padding: const EdgeInsets.all(8),
                                                  decoration: BoxDecoration(
                                                    color: Colors.grey.shade100,
                                                    borderRadius: BorderRadius.circular(8),
                                                    border: Border.all(color: Colors.grey.shade300),
                                                  ),
                                                  child: Text(
                                                    descripcion,
                                                    style: TextStyle(
                                                      fontSize: 14,
                                                      color: estaCancelada ? Colors.grey[600] : Colors.black87,
                                                      fontStyle: FontStyle.italic,
                                                    ),
                                                    maxLines: 2,
                                                    overflow: TextOverflow.ellipsis,
                                                  ),
                                                ),
                                              ),
                                            
                                            const SizedBox(height: 8),
                                            Padding(
                                              padding: const EdgeInsets.only(left: 12.0),
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    "📅 Fecha: $fecha",
                                                    style: TextStyle(
                                                      color: estaCancelada ? Colors.grey[700] : Colors.black,
                                                    ),
                                                  ),
                                                  Text(
                                                    "🕒 Hora: ${_formatearHoraAmPm(hora)}",
                                                    style: TextStyle(
                                                      color: estaCancelada ? Colors.grey[700] : Colors.black,
                                                    ),
                                                  ),
                                                  Text(
                                                    "📍 Parque: $parqueNombre",
                                                    style: TextStyle(
                                                      color: estaCancelada ? Colors.grey[700] : Colors.black,
                                                    ),
                                                  ),
                                                  Text(
                                                    "🧑 Monitor: $monitorNombre",
                                                    style: TextStyle(
                                                      color: estaCancelada ? Colors.grey[700] : Colors.black,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            const SizedBox(height: 8),
                                            Row(
                                              mainAxisAlignment: MainAxisAlignment.end,
                                              children: [
                                                TextButton.icon(
                                                  onPressed: () => _showActivityDetails(actividad),
                                                  icon: const Icon(Icons.visibility, color: Colors.blue),
                                                  label: const Text('Ver detalles', style: TextStyle(color: Colors.blue)),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showActivityDetails(Map<String, dynamic> actividad) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => DetalleActividadScreen(actividad: actividad),
      ),
    );
  }
}

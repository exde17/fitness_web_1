import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import '../utils/config.dart';
import '../auth/auth_service.dart';
import 'package:focus_detector/focus_detector.dart';

class EventosHorizontalesWidget extends StatefulWidget {
  const EventosHorizontalesWidget({
    Key? key,
  }) : super(key: key);

  @override
  State<EventosHorizontalesWidget> createState() => _EventosHorizontalesWidgetState();
}

class _EventosHorizontalesWidgetState extends State<EventosHorizontalesWidget> with AutomaticKeepAliveClientMixin {
  List<Map<String, dynamic>> _eventos = [];
  bool _isLoading = false;
  bool _hasError = false;
  final List<Color> _cardColors = [
    const Color(0xFF6A7FDB), // Azul
    const Color(0xFF2E86AB), // Azul marino
    const Color(0xFF5C946E), // Verde
    const Color(0xFFD64933), // Rojo
    const Color(0xFFFF9F1C), // Naranja
  ];
  
  final Map<String, Color> _statusColors = {
    'activo': Colors.green,
    'cancelado': Colors.red,
    'completado': Colors.blue,
    'pendiente': Colors.orange,
  };

  @override
  void initState() {
    super.initState();
    _fetchEventos();
  }

  /// Método público para refrescar los eventos desde fuera del widget
  Future<void> refreshEventos() async {
    logger.i('Refrescando eventos...');
    await _fetchEventos();
  }

  Future<void> _fetchEventos() async {
    setState(() {
      _isLoading = true;
      _hasError = false;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      final response = await http.get(
        Uri.parse('${GlobalConfig.apiHost}/evento'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        try {
          final List<dynamic> data = json.decode(response.body);
          setState(() {
            _eventos = List<Map<String, dynamic>>.from(data);
            _isLoading = false;
          });
          logger.d('Eventos cargados: ${_eventos.length}');
          
          // Depuración: Imprimir la estructura de los eventos
          for (var evento in _eventos) {
            logger.d('Evento: ${evento['nombre']}, Estado: ${evento['estado']}');
          }
        } catch (e) {
          setState(() {
            _isLoading = false;
            _hasError = true;
          });
          logger.e('Error al parsear eventos: $e');
        }
      } else {
        setState(() {
          _isLoading = false;
          _hasError = true;
        });
        logger.e('Error al obtener eventos: ${response.statusCode}');
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
        _hasError = true;
      });
      logger.e('Error de conexión: $e');
    }
  }

  String _formatDateTime(dynamic dateStr, dynamic timeStr) {
    if (dateStr == null) return 'Fecha no disponible';
    
    // Convertir a String si no lo es
    final String dateString = dateStr.toString();
    
    try {
      final date = DateTime.parse(dateString);
      final formattedDate = DateFormat('dd/MM/yyyy').format(date);
      
      if (timeStr != null) {
        try {
          // Convertir a String si no lo es
          final String timeString = timeStr.toString();
          final time = DateFormat('HH:mm').parse(timeString);
          final formattedTime = DateFormat('HH:mm').format(time);
          return '$formattedDate - $formattedTime';
        } catch (e) {
          return formattedDate;
        }
      }
      
      return formattedDate;
    } catch (e) {
      return 'Fecha inválida';
    }
  }

  // Extrae solo el día del mes de una fecha
  String _extractDay(dynamic dateStr) {
    if (dateStr == null) return '';
    
    // Convertir a String si no lo es
    final String dateString = dateStr.toString();
    
    try {
      final date = DateTime.parse(dateString);
      return DateFormat('dd').format(date);
    } catch (e) {
      return '';
    }
  }

  // Extrae el mes abreviado de una fecha
  String _extractMonth(dynamic dateStr) {
    if (dateStr == null) return '';
    
    // Convertir a String si no lo es
    final String dateString = dateStr.toString();
    
    try {
      final date = DateTime.parse(dateString);
      return DateFormat('MMM').format(date).toUpperCase();
    } catch (e) {
      return '';
    }
  }

  // Extrae la hora formateada
  String _extractTime(dynamic timeStr) {
    if (timeStr == null) return '';
    
    // Convertir a String si no lo es
    final String timeString = timeStr.toString();
    
    try {
      final time = DateFormat('HH:mm').parse(timeString);
      return DateFormat('HH:mm').format(time);
    } catch (e) {
      return '';
    }
  }
  
  // Extrae la hora formateada en AM/PM
  String _extractTimeAmPm(dynamic timeStr) {
    if (timeStr == null) return '';
    final String timeString = timeStr.toString();
    try {
      final partes = timeString.split(':');
      if (partes.length >= 2) {
        int hour = int.parse(partes[0]);
        int minute = int.parse(partes[1]);
        final ampm = hour >= 12 ? 'PM' : 'AM';
        final hour12 = hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour);
        return '${hour12.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')} $ampm';
      }
      return timeString;
    } catch (e) {
      return timeString;
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return FocusDetector(
      onFocusGained: () {
        logger.i('Widget de eventos en foco, actualizando...');
        refreshEventos();
      },
      child: _buildEventsWidget(),
    );
  }

  Widget _buildEventsWidget() {
    if (_isLoading) {
      return const SizedBox(
        height: 220,
        child: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (_hasError) {
      return SizedBox(
        height: 220,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('Error al cargar eventos'),
              TextButton.icon(
                onPressed: _fetchEventos,
                icon: const Icon(Icons.refresh),
                label: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      );
    }

    if (_eventos.isEmpty) {
      return SizedBox(
        height: 220,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('No hay eventos disponibles'),
              TextButton.icon(
                onPressed: _fetchEventos,
                icon: const Icon(Icons.refresh),
                label: const Text('Actualizar'),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Próximos Eventos',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              TextButton.icon(
                onPressed: _fetchEventos,
                icon: const Icon(Icons.refresh, size: 16),
                label: const Text('Actualizar'),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 220,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 8.0),
            itemCount: _eventos.length,
            itemBuilder: (context, index) {
              final evento = _eventos[index];
              // Usar colores diferentes para cada tarjeta
              final cardColor = _cardColors[index % _cardColors.length];
              return _buildEventoCard(evento, cardColor);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildEventoCard(Map<String, dynamic> evento, Color cardColor) {
    // Extraer valores con manejo seguro de tipos
    final String nombre = (evento['nombre'] ?? 'Sin nombre').toString();
    final String descripcion = (evento['descripcion'] ?? 'Sin descripción').toString();
    
    // Manejo seguro del estado (puede ser bool o string)
    String estado;
    if (evento['estado'] == null) {
      estado = 'activo';
    } else if (evento['estado'] is bool) {
      estado = evento['estado'] ? 'activo' : 'cancelado';
    } else {
      estado = evento['estado'].toString();
    }
    
    final String motivoCancelacion = (evento['motivoCancelacion'] ?? '').toString();
    
    // Manejo del campo lugar
    String lugarNombre = 'Lugar no especificado';
    if (evento['lugar'] != null) {
      if (evento['lugar'] is Map) {
        lugarNombre = (evento['lugar']['nombre'] ?? 'Lugar no especificado').toString();
      } else {
        lugarNombre = evento['lugar'].toString();
      }
    }
    
    // Extraer componentes de fecha y hora
    final day = _extractDay(evento['fecha']); 
    final month = _extractMonth(evento['fecha']);
    final timeAmPm = _extractTimeAmPm(evento['hora']);
    
    // Determinar el color según el estado
    final Color statusColor = _statusColors[estado.toLowerCase()] ?? cardColor;
    
    // Si está cancelado, usar color rojo
    final Color headerColor = estado.toLowerCase() == 'cancelado' ? Colors.red.shade700 : cardColor;

    return Container(
      width: 280,
      margin: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Material(
          color: Colors.white,
          child: InkWell(
            onTap: () {
              // Acción al tocar la tarjeta (opcional)
            },
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Encabezado con color
                Container(
                  height: 80,
                  decoration: BoxDecoration(
                    color: headerColor,
                  ),
                  child: Row(
                    children: [
                      // Fecha en un cuadro
                      if (day.isNotEmpty && month.isNotEmpty)
                        Container(
                          width: 70,
                          height: 80,
                          color: headerColor.withOpacity(0.8),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                day,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 28,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                month,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      // Título del evento
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      nombre,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (estado.toLowerCase() == 'cancelado')
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withOpacity(0.2),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: const Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.cancel,
                                            color: Colors.white,
                                            size: 12,
                                          ),
                                          SizedBox(width: 2),
                                          Text(
                                            'CANCELADO',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                ],
                              ),
                              if (timeAmPm.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.access_time_rounded,
                                      color: Colors.white70,
                                      size: 14,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      timeAmPm,
                                      style: const TextStyle(
                                        color: Colors.white70,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                // Contenido
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Descripción
                        Text(
                          descripcion,
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[700],
                            height: 1.3,
                          ),
                          maxLines: estado.toLowerCase() == 'cancelado' && motivoCancelacion.isNotEmpty ? 1 : 3,
                          overflow: TextOverflow.ellipsis,
                        ),
                        
                        // Motivo de cancelación (si aplica)
                        if (estado.toLowerCase() == 'cancelado' && motivoCancelacion.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: Colors.red.shade50,
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(color: Colors.red.shade200),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Row(
                                  children: [
                                    Icon(Icons.info_outline, size: 12, color: Colors.red),
                                    SizedBox(width: 4),
                                    Text(
                                      'Motivo:',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: Colors.red,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  motivoCancelacion,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.red.shade800,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        ],
                        
                        const Spacer(),
                        // Ubicación
                        Row(
                          children: [
                            Icon(Icons.location_on, size: 16, color: headerColor),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                lugarNombre,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[800],
                                  fontWeight: FontWeight.w500,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  bool get wantKeepAlive => true;
}

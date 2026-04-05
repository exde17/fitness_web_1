import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import '../utils/config.dart';
import '../auth/auth_service.dart';

class AdminEventosWidget extends StatefulWidget {
  final VoidCallback? onEventoActualizado;
  
  const AdminEventosWidget({
    super.key,
    this.onEventoActualizado,
  });

  @override
  State<AdminEventosWidget> createState() => _AdminEventosWidgetState();
}

class _AdminEventosWidgetState extends State<AdminEventosWidget> {
  List<Map<String, dynamic>> _eventos = [];
  bool _isLoading = false;
  bool _hasError = false;
  String _errorMessage = '';
  
  final Map<String, Color> _statusColors = {
    'activo': Colors.green,
    'cancelado': Colors.red,
    'completado': Colors.blue,
    'pendiente': Colors.orange,
  };
  
  // Formatea la hora en formato AM/PM
  String _formatearHoraAmPm(TimeOfDay hora) {
    final int hourIn12HourFormat = hora.hourOfPeriod == 0 ? 12 : hora.hourOfPeriod;
    final String period = hora.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hourIn12HourFormat:${hora.minute.toString().padLeft(2, '0')} $period';
  }
  
  // Selector de hora personalizado en formato AM/PM
  Future<void> _selectTimeCustom(BuildContext context, TimeOfDay initialTime, Function(TimeOfDay) onSelected) async {
    int selectedHour = initialTime.hour % 12;
    if (selectedHour == 0) selectedHour = 12;
    int selectedMinute = initialTime.minute;
    bool isAM = initialTime.hour < 12;

    await showDialog(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('Seleccionar Hora', style: TextStyle(color: Color(0xFF010066))),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Selector de hora (1-12)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('Hora: ', style: TextStyle(fontSize: 16)),
                      DropdownButton<int>(
                        value: selectedHour,
                        items: List.generate(12, (index) {
                          final hour = index + 1;
                          return DropdownMenuItem<int>(
                            value: hour,
                            child: Text(hour.toString()),
                          );
                        }),
                        onChanged: (value) {
                          setState(() {
                            selectedHour = value!;
                          });
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // Selector de minutos (0-59)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('Minuto: ', style: TextStyle(fontSize: 16)),
                      DropdownButton<int>(
                        value: selectedMinute,
                        items: List.generate(60, (index) {
                          return DropdownMenuItem<int>(
                            value: index,
                            child: Text(index.toString().padLeft(2, '0')),
                          );
                        }),
                        onChanged: (value) {
                          setState(() {
                            selectedMinute = value!;
                          });
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // Selector AM/PM
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('Período: ', style: TextStyle(fontSize: 16)),
                      DropdownButton<bool>(
                        value: isAM,
                        items: const [
                          DropdownMenuItem<bool>(
                            value: true,
                            child: Text('AM'),
                          ),
                          DropdownMenuItem<bool>(
                            value: false,
                            child: Text('PM'),
                          ),
                        ],
                        onChanged: (value) {
                          setState(() {
                            isAM = value!;
                          });
                        },
                      ),
                    ],
                  ),
                ],
              ),
              actions: [
                TextButton(
                  child: const Text('Cancelar', style: TextStyle(color: Colors.red)),
                  onPressed: () {
                    Navigator.of(context).pop();
                  },
                ),
                TextButton(
                  child: const Text('Aceptar', style: TextStyle(color: Color(0xFF010066))),
                  onPressed: () {
                    // Convertir a formato de 24 horas para TimeOfDay
                    int hour24 = selectedHour;
                    if (!isAM && selectedHour != 12) {
                      hour24 += 12;
                    } else if (isAM && selectedHour == 12) {
                      hour24 = 0;
                    }
                    final TimeOfDay time = TimeOfDay(hour: hour24, minute: selectedMinute);
                    Navigator.of(context).pop(time);
                  },
                ),
              ],
            );
          },
        );
      },
    ).then((value) {
      if (value != null && value is TimeOfDay) {
        onSelected(value);
      }
    });
  }

  @override
  void initState() {
    super.initState();
    _fetchEventos();
  }

  Future<void> _fetchEventos() async {
    setState(() {
      _isLoading = true;
      _hasError = false;
      _errorMessage = '';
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
        } catch (e) {
          setState(() {
            _isLoading = false;
            _hasError = true;
            _errorMessage = 'Error al procesar datos: $e';
          });
          logger.e('Error al parsear eventos: $e');
        }
      } else {
        setState(() {
          _isLoading = false;
          _hasError = true;
          _errorMessage = 'Error del servidor: ${response.statusCode}';
        });
        logger.e('Error al obtener eventos: ${response.statusCode}');
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
        _hasError = true;
        _errorMessage = 'Error de conexión: $e';
      });
      logger.e('Error de conexión: $e');
    }
  }

  Future<void> _cancelarEvento(String eventoId) async {
    // Mostrar diálogo para confirmar y obtener motivo
    final motivo = await _showCancelDialog();
    if (motivo == null) return; // Usuario canceló la operación
    
    setState(() {
      _isLoading = true;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      // Solo enviamos el motivo de cancelación, el backend se encargará de cambiar el estado
      final Map<String, dynamic> payload = {
        "estado": "cancelado",
        "motivoCancelacion": motivo
      };

      final response = await http.get(
        Uri.parse('${GlobalConfig.apiHost}/evento/estado/$eventoId'),
        headers: {'Authorization': 'Bearer $token'},
      );

      setState(() {
        _isLoading = false;
      });

      if (response.statusCode == 200 || response.statusCode == 201) {
        _showSnackBar('Evento cancelado correctamente', Colors.green);
        _fetchEventos(); // Recargar eventos
        if (widget.onEventoActualizado != null) {
          widget.onEventoActualizado!();
        }
      } else {
        _showSnackBar('Error al cancelar evento: ${response.body}', Colors.red);
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      _showSnackBar('Error de conexión: $e', Colors.red);
    }
  }

  Future<void> _actualizarEvento(String eventoId, Map<String, dynamic> evento) async {
    // Navegar a la pantalla de edición o mostrar un diálogo de edición
    final eventoActualizado = await _showUpdateDialog(evento);
    if (eventoActualizado == null) return; // Usuario canceló la operación
    
    setState(() {
      _isLoading = true;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      final response = await http.patch(
        Uri.parse('${GlobalConfig.apiHost}/evento/$eventoId'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: json.encode(eventoActualizado),
      );

      setState(() {
        _isLoading = false;
      });

      if (response.statusCode == 200 || response.statusCode == 201) {
        _showSnackBar('Evento actualizado correctamente', Colors.green);
        _fetchEventos(); // Recargar eventos
        if (widget.onEventoActualizado != null) {
          widget.onEventoActualizado!();
        }
      } else {
        _showSnackBar('Error al actualizar evento: ${response.body}', Colors.red);
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      _showSnackBar('Error de conexión: $e', Colors.red);
    }
  }

  Future<String?> _showCancelDialog() async {
    final motivoController = TextEditingController();
    
    return showDialog<String>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Cancelar Evento'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('¿Estás seguro de que deseas cancelar este evento?'),
              const SizedBox(height: 16),
              TextField(
                controller: motivoController,
                decoration: const InputDecoration(
                  labelText: 'Motivo de cancelación',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () {
                if (motivoController.text.trim().isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Por favor ingresa un motivo')),
                  );
                  return;
                }
                Navigator.of(context).pop(motivoController.text);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
              ),
              child: const Text('Confirmar Cancelación'),
            ),
          ],
        );
      },
    );
  }

  Future<Map<String, dynamic>?> _showUpdateDialog(Map<String, dynamic> evento) async {
    final nombreController = TextEditingController(text: evento['nombre']?.toString() ?? '');
    final descripcionController = TextEditingController(text: evento['descripcion']?.toString() ?? '');
    
    // Inicializar fecha y hora con los valores actuales
    DateTime fechaSeleccionada;
    TimeOfDay horaSeleccionada;
    
    // Parsear la fecha actual
    try {
      fechaSeleccionada = evento['fecha'] != null 
          ? DateTime.parse(evento['fecha'].toString()) 
          : DateTime.now();
    } catch (e) {
      fechaSeleccionada = DateTime.now();
    }
    
    // Parsear la hora actual
    try {
      if (evento['hora'] != null) {
        final horaStr = evento['hora'].toString();
        final partes = horaStr.split(':');
        horaSeleccionada = TimeOfDay(
          hour: int.parse(partes[0]),
          minute: int.parse(partes[1].split(':')[0]),
        );
      } else {
        horaSeleccionada = TimeOfDay.now();
      }
    } catch (e) {
      horaSeleccionada = TimeOfDay.now();
    }
    
    // Variables para mantener los valores seleccionados
    DateTime? nuevaFecha = fechaSeleccionada;
    TimeOfDay? nuevaHora = horaSeleccionada;
    
    return showDialog<Map<String, dynamic>>(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setState) {
            // Función para seleccionar fecha
            Future<void> _seleccionarFecha() async {
              final DateTime? picked = await showDatePicker(
                context: context,
                initialDate: nuevaFecha!,
                firstDate: DateTime(2000),
                lastDate: DateTime(2101),
                locale: const Locale('es', 'ES'),
                builder: (context, child) {
                  return Theme(
                    data: ThemeData.light().copyWith(
                      colorScheme: const ColorScheme.light(
                        primary: Color(0xFF010066),
                        onPrimary: Colors.white,
                      ),
                    ),
                    child: child!,
                  );
                },
              );
              
              if (picked != null && picked != nuevaFecha) {
                setState(() {
                  nuevaFecha = picked;
                });
              }
            }
            
            // Función para seleccionar hora con el selector personalizado
            Future<void> _seleccionarHora() async {
              await _selectTimeCustom(context, nuevaHora!, (picked) {
                setState(() {
                  nuevaHora = picked;
                });
              });
            }
            
            // Formatear fecha para mostrar
            String _formatFecha(DateTime fecha) {
              return DateFormat('dd/MM/yyyy').format(fecha);
            }
            
            return AlertDialog(
              title: const Text('Actualizar Evento'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nombreController,
                      decoration: const InputDecoration(
                        labelText: 'Nombre del evento',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: descripcionController,
                      decoration: const InputDecoration(
                        labelText: 'Descripción',
                        border: OutlineInputBorder(),
                      ),
                      maxLines: 3,
                    ),
                    const SizedBox(height: 16),
                    
                    // Selector de fecha
                    InkWell(
                      onTap: _seleccionarFecha,
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Fecha',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.calendar_today),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(_formatFecha(nuevaFecha!)),
                            const Icon(Icons.arrow_drop_down),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    
                    // Selector de hora
                    InkWell(
                      onTap: _seleccionarHora,
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Hora',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.access_time),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(_formatearHoraAmPm(nuevaHora!)),
                            const Icon(Icons.arrow_drop_down),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancelar'),
                ),
                ElevatedButton(
                  onPressed: () {
                    if (nombreController.text.trim().isEmpty || 
                        descripcionController.text.trim().isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Por favor completa todos los campos')),
                      );
                      return;
                    }
                    
                    // Formatear fecha y hora para enviar al backend
                    final fechaFormateada = DateFormat('yyyy-MM-dd').format(nuevaFecha!);
                    // Asegurarse de que la hora se envía en formato 24h para el backend
                    final horaFormateada = DateFormat('HH:mm').format(
                      DateTime(2022, 1, 1, nuevaHora!.hour, nuevaHora!.minute)
                    );
                    
                    Navigator.of(context).pop({
                      'nombre': nombreController.text,
                      'descripcion': descripcionController.text,
                      'fecha': fechaFormateada,
                      'hora': horaFormateada,
                    });
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF010066),
                  ),
                  child: const Text('Actualizar'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showSnackBar(String message, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color,
      ),
    );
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
          final partes = timeString.split(':');
          int hour = int.parse(partes[0]);
          int minute = int.parse(partes[1]);
          final dt = DateTime(date.year, date.month, date.day, hour, minute);
          final formattedTime = DateFormat('hh:mm a').format(dt);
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

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (_hasError) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Error al cargar eventos\n$_errorMessage',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.red),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _fetchEventos,
              icon: const Icon(Icons.refresh),
              label: const Text('Reintentar'),
            ),
          ],
        ),
      );
    }

    if (_eventos.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('No hay eventos disponibles'),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _fetchEventos,
              icon: const Icon(Icons.refresh),
              label: const Text('Actualizar'),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      key: const Key('eventos_refresh_indicator'),
      onRefresh: _fetchEventos,
      child: ListView.builder(
        itemCount: _eventos.length,
        itemBuilder: (context, index) {
          final evento = _eventos[index];
          return _buildEventoCard(evento);
        },
      ),
    );
  }

  Widget _buildEventoCard(Map<String, dynamic> evento) {
    // Extraer valores con manejo seguro de tipos
    final String id = (evento['_id'] ?? evento['id'] ?? '').toString();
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
    
    final fechaHora = _formatDateTime(evento['fecha'], evento['hora']);
    final Color statusColor = _statusColors[estado.toLowerCase()] ?? Colors.grey;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: estado.toLowerCase() == 'cancelado' ? Colors.red.shade200 : Colors.transparent,
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Encabezado con estado
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: statusColor.withOpacity(0.1),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(12),
                topRight: Radius.circular(12),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    nombre,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: statusColor),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        estado.toLowerCase() == 'cancelado' ? Icons.cancel : 
                        estado.toLowerCase() == 'completado' ? Icons.check_circle : 
                        Icons.event_available,
                        size: 16,
                        color: statusColor,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        estado.toUpperCase(),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: statusColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          
          // Contenido
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Descripción
                Text(
                  descripcion,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[700],
                  ),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 12),
                
                // Información adicional
                Row(
                  children: [
                    const Icon(Icons.location_on, size: 16, color: Colors.blue),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        lugarNombre,
                        style: const TextStyle(fontSize: 13),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.calendar_today, size: 16, color: Colors.green),
                    const SizedBox(width: 4),
                    Text(
                      fechaHora,
                      style: const TextStyle(fontSize: 13),
                    ),
                  ],
                ),
                
                // Motivo de cancelación (si aplica)
                if (estado.toLowerCase() == 'cancelado' && motivoCancelacion.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.red.shade200),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.info_outline, size: 16, color: Colors.red),
                            SizedBox(width: 4),
                            Text(
                              'Motivo de cancelación:',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.red,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          motivoCancelacion,
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.red.shade800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                
                // Botones de acción
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    // Botón de actualizar (solo si no está cancelado)
                    if (estado.toLowerCase() != 'cancelado')
                      TextButton.icon(
                        onPressed: () => _actualizarEvento(id, evento),
                        icon: const Icon(Icons.edit, size: 18),
                        label: const Text('Actualizar'),
                      ),
                    const SizedBox(width: 8),
                    // Botón de cancelar (solo si no está cancelado)
                    if (estado.toLowerCase() != 'cancelado')
                      TextButton.icon(
                        onPressed: () => _cancelarEvento(id),
                        icon: const Icon(Icons.cancel, size: 18, color: Colors.red),
                        label: const Text(
                          'Cancelar',
                          style: TextStyle(color: Colors.red),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ignore_for_file: use_build_context_synchronously

import 'dart:convert';
import 'package:fitness/auth/auth_service.dart';
import 'package:fitness/utils/config.dart';
import 'package:fitness/utils/customDrawer.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ActividadesDiaScreen extends StatefulWidget {
  const ActividadesDiaScreen({super.key});

  @override
  State<ActividadesDiaScreen> createState() => _ActividadesDiaScreenState();
}

class _ActividadesDiaScreenState extends State<ActividadesDiaScreen> {
  List<Map<String, dynamic>> _actividades = [];
  bool _isLoading = true;
  TimeOfDay? _selectedHora;

  @override
  void initState() {
    super.initState();
    _fetchActividadesDia();
  }

  Future<void> _fetchActividadesDia() async {
    setState(() => _isLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      final response = await http.get(
        Uri.parse('${GlobalConfig.apiHost}/actividades/monitor'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        logger.i('Actividades del día obtenidas con éxito ${response.body}');

        // Decodificar la respuesta y asegurarse de que todos los campos necesarios existan
        final List<dynamic> responseData = json.decode(response.body);
        final List<Map<String, dynamic>> actividades = [];

        for (var item in responseData) {
          // Convertir cada item a Map<String, dynamic> y asegurarse de que tenga todos los campos necesarios
          final Map<String, dynamic> actividad =
              Map<String, dynamic>.from(item);

          // Imprimir el ID para depuración
          logger.i(
              'ID de actividad: ${actividad['_id'] ?? actividad['id'] ?? 'No tiene ID'}');
          logger.i('Estado de actividad: ${actividad['estado']}');
          logger.i('Motivo cancelado: ${actividad['motivoCancelado']}');
          logger.i('Tipo de actividad: ${actividad['tipoActividad']}');

          // Asegurarse de que todos los campos necesarios existan
          if (!actividad.containsKey('nombre')) {
            actividad['nombre'] = 'Sin nombre';
          }

          if (!actividad.containsKey('hora')) {
            actividad['hora'] = 'Hora no especificada';
          }

          if (!actividad.containsKey('fecha')) {
            actividad['fecha'] = 'Fecha no especificada';
          }

          if (!actividad.containsKey('parque') || actividad['parque'] == null) {
            actividad['parque'] = {'nombre': 'Parque no especificado'};
          } else if (!actividad['parque'].containsKey('nombre')) {
            actividad['parque']['nombre'] = 'Parque sin nombre';
          }

          if (!actividad.containsKey('user') || actividad['user'] == null) {
            actividad['user'] = {'datosGenerales': []};
          } else if (!actividad['user'].containsKey('datosGenerales')) {
            actividad['user']['datosGenerales'] = [];
          }

          // Agregar la actividad a la lista
          actividades.add(actividad);
        }

        setState(() {
          _actividades = actividades;
        });
      } else {
        logger.e('Error al obtener actividades: ${response.body}');
        _showError('Error al obtener actividades');
      }
    } catch (e) {
      logger.e('Error de conexión: $e');
      _showError('Error de conexión');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<List<Map<String, String>>> _fetchParques() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      final response = await http.get(
        Uri.parse('${GlobalConfig.apiHost}/parque'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data
            .map((parque) => {
                  'id': parque['id'].toString(),
                  'nombre': parque['nombre'].toString(),
                })
            .toList();
      } else {
        logger.e('Error al obtener parques: ${response.body}');
        return [];
      }
    } catch (e) {
      logger.e('Error al obtener parques: $e');
      return [];
    }
  }

  Future<List<Map<String, String>>> _fetchTiposActividad() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      final response = await http.get(
        Uri.parse('${GlobalConfig.apiHost}/tipo-actividad'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data
            .map((tipo) => {
                  'id': tipo['id'].toString(),
                  'nombre': tipo['nombre'].toString(),
                })
            .toList();
      } else {
        logger.e('Error al obtener tipos de actividad: ${response.body}');
        return [];
      }
    } catch (e) {
      logger.e('Error al obtener tipos de actividad: $e');
      return [];
    }
  }

  void _showError(String error) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(error), backgroundColor: Colors.red),
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.green),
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

  Future<void> cancelarActividad(String actividadId) async {
    String motivoCancelado = '';

    // Show dialog to confirm cancellation and get reason
    bool? shouldCancel = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Cancelar Actividad'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('¿Está seguro que desea cancelar esta actividad?'),
              const SizedBox(height: 16),
              TextField(
                decoration: const InputDecoration(
                  labelText: 'Motivo de cancelación',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
                onChanged: (value) {
                  motivoCancelado = value;
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('No'),
            ),
            ElevatedButton(
              onPressed: () {
                if (motivoCancelado.trim().isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content:
                          Text('Por favor, ingrese un motivo de cancelación'),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }
                Navigator.of(context).pop(true);
              },
              child: const Text('Sí, Cancelar'),
            ),
          ],
        );
      },
    );

    if (shouldCancel != true) {
      return;
    }

    setState(() => _isLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      final response = await http.patch(
        Uri.parse('${GlobalConfig.apiHost}/actividades/cancelar/$actividadId'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: json.encode({
          'estado': false,
          'motivoCancelado': motivoCancelado,
        }),
      );

      logger.i(
          'Respuesta del servidor: ${response.statusCode} - ${response.body}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        _showMessage('Actividad cancelada con éxito');
        // Refresh the activity list
        await _fetchActividadesDia();
      } else {
        _showError('No se pudo cancelar la actividad: ${response.body}');
        logger.e(
            'Error al cancelar actividad: ${response.statusCode} - ${response.body}');
      }
    } catch (e) {
      _showError('Error de conexión');
      logger.e('Error en cancelarActividad(): $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // Método seguro para obtener valores anidados
  String getNestedValue(
      Map<String, dynamic> map, List<String> keys, String defaultValue) {
    dynamic current = map;
    for (String key in keys) {
      if (current is Map && current.containsKey(key) && current[key] != null) {
        current = current[key];
      } else {
        return defaultValue;
      }
    }
    return current?.toString() ?? defaultValue;
  }

  // Método para formatear la hora en formato AM/PM
  // String _formatearHoraAmPm(String hora24) {
  //   try {
  //     final partes = hora24.split(':');
  //     if (partes.length >= 2) {
  //       int hour = int.parse(partes[0]);
  //       int minute = int.parse(partes[1]);
  //       final ampm = hour >= 12 ? 'PM' : 'AM';
  //       final hour12 = hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour);
  //       return '${hour12.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')} $ampm';
  //     }
  //     return hora24;
  //   } catch (e) {
  //     logger.e('Error al formatear hora: $e');
  //     return hora24;
  //   }
  // }

  // Método para obtener el nombre del tipo de actividad de forma segura
  String getNombreTipoActividad(Map<String, dynamic> actividad) {
    try {
      // Verificar si tipoActividad es un objeto
      if (actividad.containsKey('tipoActividad') &&
          actividad['tipoActividad'] is Map) {
        return actividad['tipoActividad']['nombre'] ?? 'Sin nombre';
      }
      // Si tipoActividad es una cadena
      else if (actividad.containsKey('tipoActividad') &&
          actividad['tipoActividad'] is String) {
        return actividad['tipoActividad'];
      }
      // Si no hay tipoActividad, usar el nombre de la actividad como respaldo
      else if (actividad.containsKey('nombre')) {
        return actividad['nombre'];
      }
      return 'Sin nombre';
    } catch (e) {
      logger.e('Error al obtener nombre de tipo de actividad: $e');
      return 'Sin nombre';
    }
  }

  // Método para formatear la hora en formato AM/PM
  // Dentro de _DetalleActividadScreenState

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

  // Método para formatear la fecha
  String formatearFecha(String fecha) {
    if (fecha == 'Fecha no especificada') return fecha;

    try {
      // Convertir la fecha en formato YYYY-MM-DD a un objeto DateTime
      final DateTime dateTime = DateTime.parse(fecha);

      // Formatear la fecha como DD/MM/YYYY
      return "${dateTime.day.toString().padLeft(2, '0')}/${dateTime.month.toString().padLeft(2, '0')}/${dateTime.year}";
    } catch (e) {
      logger.e('Error al formatear fecha: $e');
      return fecha;
    }
  }

  //////////////////////////////////////////////
  Future<void> _seleccionarHora() async {
    // Valores iniciales
    final now = DateTime.now();
    int selectedHour = now.hour % 12;
    if (selectedHour == 0) selectedHour = 12;
    int selectedMinute = now.minute;
    bool isAM = now.hour < 12;

    // Mostrar un diálogo personalizado
    await showDialog(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('Seleccionar Hora',
                  style: TextStyle(color: Colors.deepPurple)),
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
                  child: const Text('Cancelar',
                      style: TextStyle(color: Colors.red)),
                  onPressed: () {
                    Navigator.of(context).pop();
                  },
                ),
                TextButton(
                  child: const Text('Aceptar',
                      style: TextStyle(color: Colors.deepPurple)),
                  onPressed: () {
                    // Convertir a formato de 24 horas para TimeOfDay
                    int hour24 = selectedHour;
                    if (!isAM && selectedHour != 12) {
                      hour24 += 12;
                    } else if (isAM && selectedHour == 12) {
                      hour24 = 0;
                    }

                    final TimeOfDay time =
                        TimeOfDay(hour: hour24, minute: selectedMinute);
                    Navigator.of(context).pop(time);
                  },
                ),
              ],
            );
          },
        );
      },
    ).then((value) {
      if (value != null) {
        setState(() {
          _selectedHora = value;
        });
      }
    });
  }
  /////////////////////////////////////////////

  Future<void> _updateActivity(
    String actividadId,
    String fecha,
    String hora,
    String tipoActividadId,
    String parqueId,
    String descripcion,
  ) async {
    setState(() => _isLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      // Formatear la hora a formato AM/PM
      final String horaAmPm = _formatearHoraAmPm(hora);

      final response = await http.patch(
        Uri.parse('${GlobalConfig.apiHost}/actividades/$actividadId'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: json.encode({
          'fecha': fecha,
          'hora': horaAmPm,
          'tipoActividad': tipoActividadId,
          'parque': parqueId,
          'descripcion': descripcion.isNotEmpty ? descripcion : null,
        }),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        _showMessage('Actividad actualizada con éxito');
        await _fetchActividadesDia(); // Refrescar la lista de actividades
      } else {
        _showError('No se pudo actualizar la actividad: ${response.body}');
        logger.e(
            'Error al actualizar actividad: ${response.statusCode} - ${response.body}');
      }
    } catch (e) {
      _showError('Error de conexión');
      logger.e('Error en _updateActivity(): $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _showEditActivityDialog(Map<String, dynamic> actividad) async {
    final TextEditingController fechaController =
        TextEditingController(text: actividad['fecha']);
    final TextEditingController horaController = TextEditingController(
      text: _formatearHoraAmPm(actividad['hora'] ?? '00:00'), // Formatear la hora inicial
    );
    final TextEditingController descripcionController =
        TextEditingController(text: actividad['descripcion'] ?? '');

    String tipoActividadSeleccionado = actividad['tipoActividad']?['id'] ?? '';
    String parqueSeleccionado = actividad['parque']?['id'] ?? '';

    // Cargar datos dinámicos
    final List<Map<String, String>> tiposActividad =
        await _fetchTiposActividad();
    final List<Map<String, String>> parques = await _fetchParques();

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Editar Actividad'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Selector de fecha
                TextField(
                  controller: fechaController,
                  readOnly: true,
                  decoration: const InputDecoration(
                    labelText: 'Fecha',
                    border: OutlineInputBorder(),
                  ),
                  onTap: () async {
                    final DateTime? pickedDate = await showDatePicker(
                      context: context,
                      initialDate: DateTime.now(),
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2100),
                    );
                    if (pickedDate != null) {
                      fechaController.text =
                          "${pickedDate.year}-${pickedDate.month.toString().padLeft(2, '0')}-${pickedDate.day.toString().padLeft(2, '0')}";
                    }
                  },
                ),
                const SizedBox(height: 8),
                // Selector de hora
                TextField(
                  controller: horaController,
                  readOnly: true,
                  decoration: const InputDecoration(
                    labelText: 'Hora',
                    border: OutlineInputBorder(),
                  ),
                  onTap: () async {
                    await _seleccionarHora();
                    if (_selectedHora != null) {
                      // Formatear la hora seleccionada a formato AM/PM
                      final String horaAmPm = _formatearHoraAmPm(
                        "${_selectedHora!.hour.toString().padLeft(2, '0')}:${_selectedHora!.minute.toString().padLeft(2, '0')}",
                      );
                      // Asignar la hora formateada al controlador
                      horaController.text = horaAmPm;
                    }
                  },
                ),
                const SizedBox(height: 8),
                // Dropdown para seleccionar el tipo de actividad
                DropdownButtonFormField<String>(
                  value: tipoActividadSeleccionado.isNotEmpty
                      ? tipoActividadSeleccionado
                      : tiposActividad.first['id'],
                  items: tiposActividad
                      .map((tipo) => DropdownMenuItem(
                            value: tipo['id'],
                            child: Text(tipo['nombre'] ?? ''),
                          ))
                      .toList(),
                  onChanged: (value) {
                    tipoActividadSeleccionado = value!;
                  },
                  decoration: const InputDecoration(
                    labelText: 'Tipo de Actividad',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                // Dropdown para seleccionar el parque
                DropdownButtonFormField<String>(
                  value: parqueSeleccionado.isNotEmpty
                      ? parqueSeleccionado
                      : parques.first['id'],
                  items: parques
                      .map((parque) => DropdownMenuItem(
                            value: parque['id'],
                            child: Text(parque['nombre'] ?? ''),
                          ))
                      .toList(),
                  onChanged: (value) {
                    parqueSeleccionado = value!;
                  },
                  decoration: const InputDecoration(
                    labelText: 'Parque',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                // Campo para editar la descripción
                TextField(
                  controller: descripcionController,
                  decoration: const InputDecoration(
                    labelText: 'Descripción',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 3,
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
              onPressed: () async {
                await _updateActivity(
                  actividad['id'] ?? actividad['_id'] ?? '',
                  fechaController.text,
                  horaController.text,
                  tipoActividadSeleccionado.isNotEmpty
                      ? tipoActividadSeleccionado
                      : '',
                  parqueSeleccionado.isNotEmpty ? parqueSeleccionado : '',
                  descripcionController.text,
                );
                Navigator.of(context).pop();
              },
              child: const Text('Guardar'),
            ),
          ],
        );
      },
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
            title: const Text('Lista de Actividades',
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
        drawer: const CustomDrawer(),
        // appBar: PreferredSize(
        //   preferredSize: const Size.fromHeight(37.0), // Adjust height as needed
        //   child: AppBar(
        //     elevation: 0, // Quitar sombra
        //     backgroundColor:
        //         const Color(0xFF010066), // FF es la opacidad al 100%
        //     iconTheme: const IconThemeData(
        //         color: Colors.white), // Aquí se cambia a blanco
        //     //icon
        //     actions: [
        //       Padding(
        //         padding: const EdgeInsets.only(right: 16.0),
        //         child: Image.asset(
        //           'assets/img/modelo.jpg', // Ruta de la imagen en assets
        //           height: 100, // Ajusta el tamaño de la imagen
        //           width: 180,
        //         ),
        //       ),
        //     ],
        //   ),

        body: Stack(children: [
          // poner un titulo
          /// 🔹 Fondo de pantalla
          Positioned.fill(
            child: Image.asset(
              'assets/img/fondo8.jpg',
              fit: BoxFit.cover,
            ),
          ),
          _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _actividades.isEmpty
                  ? const Center(
                      child: Text("No hay actividades programadas para hoy"))
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _actividades.length,
                      itemBuilder: (context, index) {
                        final actividad = _actividades[index];

                        // Obtener valores de forma segura
                        final nombreTipoActividad =
                            getNombreTipoActividad(actividad);
                        final hora =
                            actividad['hora'] ?? 'Hora no especificada';
                        final fecha = formatearFecha(
                            actividad['fecha'] ?? 'Fecha no especificada');
                        final parqueNombre = getNestedValue(actividad,
                            ['parque', 'nombre'], 'Parque no especificado');
                        // Obtener la descripción de la actividad
                        final descripcion = actividad['descripcion'] ?? '';
                        // Obtener el nombre del monitor de forma más simple
                        String monitorNombre = 'Sin nombre';
                        try {
                          if (actividad['user'] != null &&
                              actividad['user']['datosGenerales'] != null &&
                              actividad['user']['datosGenerales'] is List &&
                              actividad['user']['datosGenerales'].isNotEmpty) {
                            monitorNombre = actividad['user']['datosGenerales']
                                    [0]['name'] ??
                                'Sin nombre';
                            logger.i(
                                'Nombre del monitor encontrado: $monitorNombre');
                          }
                        } catch (e) {
                          logger.e('Error al obtener nombre del monitor: $e');
                        }

                        // Verificar si la actividad está cancelada
                        final bool estaCancelada =
                            actividad.containsKey('estado') &&
                                actividad['estado'] != null &&
                                actividad['estado'] == false;

                        // Obtener el motivo de cancelación si existe
                        final tieneMotivoCancel = actividad
                                .containsKey('motivoCancelado') &&
                            actividad['motivoCancelado'] != null &&
                            actividad['motivoCancelado'].toString().isNotEmpty;

                        final motivoCancelado = tieneMotivoCancel
                            ? actividad['motivoCancelado'].toString()
                            : '';

                        // Obtener el ID de forma segura - buscar en diferentes propiedades posibles
                        String actividadId = '';
                        if (actividad.containsKey('_id') &&
                            actividad['_id'] != null) {
                          actividadId = actividad['_id'].toString();
                        } else if (actividad.containsKey('id') &&
                            actividad['id'] != null) {
                          actividadId = actividad['id'].toString();
                        } else {
                          // Si no hay ID, intentar usar otro identificador único
                          actividadId =
                              '${actividad['nombre']}_${actividad['fecha']}_${actividad['hora']}'
                                  .replaceAll(' ', '_');
                        }

                        logger.i('ID para cancelar: $actividadId');

                        return Card(
                          elevation: 4,
                          margin: const EdgeInsets.only(bottom: 12),
                          // Cambiar el color de fondo si está cancelada
                          color:
                              estaCancelada ? Colors.grey[200] : Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                            // Agregar un borde rojo si está cancelada
                            side: estaCancelada
                                ? const BorderSide(
                                    color: Colors.red, width: 1.5)
                                : BorderSide.none,
                          ),
                          child: InkWell(
                            onTap: () => _showActivityDetails(actividad),
                            borderRadius: BorderRadius.circular(15),
                            child: Padding(
                              padding: const EdgeInsets.all(12.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      CircleAvatar(
                                        backgroundColor: estaCancelada
                                            ? Colors.red
                                            : Colors.deepPurple,
                                        child: Icon(
                                            estaCancelada
                                                ? Icons.cancel
                                                : Icons.event,
                                            color: Colors.white),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              nombreTipoActividad,
                                              style: TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 16,
                                                // Texto tachado si está cancelada
                                                decoration: estaCancelada
                                                    ? TextDecoration.lineThrough
                                                    : TextDecoration.none,
                                                color: estaCancelada
                                                    ? Colors.grey[700]
                                                    : Colors.black,
                                              ),
                                            ),
                                            // Mostrar etiqueta de cancelada
                                            if (estaCancelada)
                                              Container(
                                                margin: const EdgeInsets.only(
                                                    top: 4),
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 8,
                                                        vertical: 2),
                                                decoration: BoxDecoration(
                                                  color: Colors.red,
                                                  borderRadius:
                                                      BorderRadius.circular(4),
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
                                      padding: const EdgeInsets.only(
                                          top: 8, left: 12),
                                      child: Container(
                                        width: double.infinity,
                                        padding: const EdgeInsets.all(8),
                                        decoration: BoxDecoration(
                                          color: Colors.grey.shade100,
                                          borderRadius:
                                              BorderRadius.circular(8),
                                          border: Border.all(
                                              color: Colors.grey.shade300),
                                        ),
                                        child: Text(
                                          descripcion,
                                          style: TextStyle(
                                            fontSize: 14,
                                            color: estaCancelada
                                                ? Colors.grey[600]
                                                : Colors.black87,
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
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          "📅 Fecha: $fecha",
                                          style: TextStyle(
                                            color: estaCancelada
                                                ? Colors.grey[700]
                                                : Colors.black,
                                          ),
                                        ),
                                        Text(
                                          "🕒 Hora: ${_formatearHoraAmPm(hora)}",
                                          style: TextStyle(
                                            color: estaCancelada
                                                ? Colors.grey[700]
                                                : Colors.black,
                                          ),
                                        ),
                                        Text(
                                          "📍 Parque: $parqueNombre",
                                          style: TextStyle(
                                            color: estaCancelada
                                                ? Colors.grey[700]
                                                : Colors.black,
                                          ),
                                        ),
                                        Text(
                                          "🧑 Monitor: $monitorNombre",
                                          style: TextStyle(
                                            color: estaCancelada
                                                ? Colors.grey[700]
                                                : Colors.black,
                                          ),
                                        ),
                                        // Mostrar motivo de cancelación si existe
                                        if (estaCancelada && tieneMotivoCancel)
                                          Padding(
                                            padding:
                                                const EdgeInsets.only(top: 8),
                                            child: Text(
                                              "❌ Motivo: $motivoCancelado",
                                              style: const TextStyle(
                                                color: Colors.red,
                                                fontWeight: FontWeight.bold,
                                              ),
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
                                        onPressed: () =>
                                            _showActivityDetails(actividad),
                                        icon: const Icon(Icons.visibility,
                                            color: Colors.blue),
                                        label: const Text('Ver detalles',
                                            style:
                                                TextStyle(color: Colors.blue)),
                                      ),
                                      // Mostrar el botón de cancelar solo si la actividad no está cancelada
                                      if (!estaCancelada)
                                        TextButton.icon(
                                          onPressed: () =>
                                              cancelarActividad(actividadId),
                                          icon: const Icon(Icons.cancel,
                                              color: Colors.red),
                                          label: const Text('Cancelar',
                                              style:
                                                  TextStyle(color: Colors.red)),
                                        ),
                                      if (!estaCancelada)
                                        TextButton.icon(
                                          onPressed: () =>
                                              _showEditActivityDialog(
                                                  actividad),
                                          icon: const Icon(Icons.edit,
                                              color: Colors.orange),
                                          label: const Text('Editar',
                                              style: TextStyle(
                                                  color: Colors.orange)),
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
        ]));
  }
}

class DetalleActividadScreen extends StatefulWidget {
  final Map<String, dynamic> actividad;

  const DetalleActividadScreen({super.key, required this.actividad});

  @override
  State<DetalleActividadScreen> createState() => _DetalleActividadScreenState();
}

class _DetalleActividadScreenState extends State<DetalleActividadScreen> {
  bool _isLoading = false;
  bool _isSuperAdmin = false;

  // Método para formatear la hora en formato AM/PM
  // String _formatearHoraAmPm(String hora24) {
  //   try {
  //     final partes = hora24.split(':');
  //     if (partes.length >= 2) {
  //       int hour = int.parse(partes[0]);
  //       int minute = int.parse(partes[1]);
  //       final ampm = hour >= 12 ? 'PM' : 'AM';
  //       final hour12 = hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour);
  //       return '${hour12.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')} $ampm';
  //     }
  //     return hora24;
  //   } catch (e) {
  //     logger.e('Error al formatear hora: $e');
  //     return hora24;
  //   }
  // }

  String _formatearHoraAmPm(String hora24) {
    try {
      // Si viene como "10:30:00" o "10:30"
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

  @override
  void initState() {
    super.initState();
    _checkUserRole();
  }

  // Método para verificar si el usuario es superAdmin
  Future<void> _checkUserRole() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userRole = prefs.getString('role');
      logger.i('Rol del usuarioxx: $userRole');
      setState(() {
        _isSuperAdmin = userRole != null && userRole.contains('superAdmin');
      });
      logger.i('Rol del usuario: $userRole, Es superAdmin: $_isSuperAdmin');
    } catch (e) {
      logger.e('Error al verificar el rol del usuario: $e');
    }
  }

  // Método para habilitar la calificación de la actividad
  Future<void> _habilitarCalificacion() async {
    setState(() => _isLoading = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      // Obtener el ID de la actividad
      String actividadId = '';
      if (widget.actividad.containsKey('_id') &&
          widget.actividad['_id'] != null) {
        actividadId = widget.actividad['_id'].toString();
      } else if (widget.actividad.containsKey('id') &&
          widget.actividad['id'] != null) {
        actividadId = widget.actividad['id'].toString();
      }

      logger.i('Habilitando calificación para actividad ID: $actividadId');

      final response = await http.patch(
        Uri.parse(
            '${GlobalConfig.apiHost}/actividades/checkAsistenca/$actividadId'),
        headers: {'Authorization': 'Bearer $token'},
      );

      logger.i(
          'Respuesta del servidor: ${response.statusCode} - ${response.body}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        // Actualizar el estado local para reflejar el cambio inmediatamente
        setState(() {
          widget.actividad['checkAsistencia'] = true;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Actividad habilitada para calificación'),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al habilitar la actividad: ${response.body}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      logger.e('Error al habilitar calificación: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error de conexión: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // Método para deshabilitar la calificación de la actividad
  Future<void> _deshabilitarCalificacion() async {
    setState(() => _isLoading = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      // Obtener el ID de la actividad
      String actividadId = '';
      if (widget.actividad.containsKey('_id') &&
          widget.actividad['_id'] != null) {
        actividadId = widget.actividad['_id'].toString();
      } else if (widget.actividad.containsKey('id') &&
          widget.actividad['id'] != null) {
        actividadId = widget.actividad['id'].toString();
      }

      logger.i('Deshabilitando calificación para actividad ID: $actividadId');

      final response = await http.patch(
        Uri.parse(
            '${GlobalConfig.apiHost}/actividades/checkAsistenca/$actividadId'),
        headers: {'Authorization': 'Bearer $token'},
      );

      logger.i(
          'Respuesta del servidor: ${response.statusCode} - ${response.body}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        // Actualizar el estado local para reflejar el cambio inmediatamente
        setState(() {
          widget.actividad['checkAsistencia'] = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Actividad deshabilitada para calificación'),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content:
                Text('Error al deshabilitar la actividad: ${response.body}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      logger.e('Error al deshabilitar calificación: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error de conexión: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // Método para obtener el nombre del monitor de forma segura
  String getNombreMonitor(Map<String, dynamic> actividad) {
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

  // Método para formatear la fecha
  String formatearFecha(String fecha) {
    if (fecha == 'Fecha no especificada') return fecha;

    try {
      // Convertir la fecha en formato YYYY-MM-DD a un objeto DateTime
      final DateTime dateTime = DateTime.parse(fecha);

      // Formatear la fecha como DD/MM/YYYY
      return "${dateTime.day.toString().padLeft(2, '0')}/${dateTime.month.toString().padLeft(2, '0')}/${dateTime.year}";
    } catch (e) {
      logger.e('Error al formatear fecha: $e');
      return fecha;
    }
  }

  // Método seguro para obtener valores anidados
  String getNestedValue(
      Map<String, dynamic> map, List<String> keys, String defaultValue) {
    dynamic current = map;
    for (String key in keys) {
      if (current is Map && current.containsKey(key) && current[key] != null) {
        current = current[key];
      } else {
        return defaultValue;
      }
    }
    return current?.toString() ?? defaultValue;
  }

  // Método para obtener el nombre del tipo de actividad de forma segura
  String getNombreTipoActividad(Map<String, dynamic> actividad) {
    try {
      // Verificar si tipoActividad es un objeto
      if (actividad.containsKey('tipoActividad') &&
          actividad['tipoActividad'] is Map) {
        return actividad['tipoActividad']['nombre'] ?? 'Sin nombre';
      }
      // Si tipoActividad es una cadena
      else if (actividad.containsKey('tipoActividad') &&
          actividad['tipoActividad'] is String) {
        return actividad['tipoActividad'];
      }
      // Si no hay tipoActividad, usar el nombre de la actividad como respaldo
      else if (actividad.containsKey('nombre')) {
        return actividad['nombre'];
      }
      return 'Sin nombre';
    } catch (e) {
      logger.e('Error al obtener nombre de tipo de actividad: $e');
      return 'Sin nombre';
    }
  }

  @override
  Widget build(BuildContext context) {
    // Obtener valores de forma segura
    final nombreTipoActividad = getNombreTipoActividad(widget.actividad);
    final fecha =
        formatearFecha(widget.actividad['fecha'] ?? 'Fecha no especificada');
    final hora = widget.actividad['hora'] ?? 'Hora no especificada';
    final parqueNombre = getNestedValue(
        widget.actividad, ['parque', 'nombre'], 'Parque no especificado');

    // Obtener la descripción de la actividad
    final descripcion = widget.actividad['descripcion'] ?? '';

    // Obtener el nombre del monitor usando el método dedicado
    final monitorNombre = getNombreMonitor(widget.actividad);

    // Verificar si la actividad está cancelada
    final bool estaCancelada = widget.actividad.containsKey('estado') &&
        widget.actividad['estado'] != null &&
        widget.actividad['estado'] == false;

    // Verificar si la calificación está habilitada
    final bool checkAsistencia = widget.actividad['checkAsistencia'] == true;

    // Verificar si existe motivoCancelado y no es nulo
    final tieneMotivoCancel = widget.actividad.containsKey('motivoCancelado') &&
        widget.actividad['motivoCancelado'] != null &&
        widget.actividad['motivoCancelado'].toString().isNotEmpty;

    final motivoCancelado = tieneMotivoCancel
        ? widget.actividad['motivoCancelado'].toString()
        : 'No especificado';

    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(37.0),
        child: AppBar(
          elevation: 0,
          backgroundColor: const Color(0xFF010066),
          iconTheme: const IconThemeData(color: Colors.white),
          title: const Text('Detalle Actividad',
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
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // Banner de cancelación si la actividad está cancelada
            if (estaCancelada)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.red.shade100,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.red, width: 1),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.cancel, color: Colors.red),
                        SizedBox(width: 8),
                        Text(
                          'ACTIVIDAD CANCELADA',
                          style: TextStyle(
                            color: Colors.red,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                    if (tieneMotivoCancel) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Motivo: $motivoCancelado',
                        style: const TextStyle(
                          color: Colors.red,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ],
                ),
              ),

            Card(
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                // Borde rojo si está cancelada
                side: estaCancelada
                    ? const BorderSide(color: Colors.red, width: 1.5)
                    : BorderSide.none,
              ),
              // Color de fondo gris si está cancelada
              color: estaCancelada ? Colors.grey[100] : Colors.white,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _infoTile("📅 Fecha", fecha, estaCancelada),
                    _infoTile(
                        "🕒 Hora", _formatearHoraAmPm(hora), estaCancelada),
                    _infoTile("📍 Parque", parqueNombre, estaCancelada),
                    _infoTile("🧑 Monitor", monitorNombre, estaCancelada),

                    const SizedBox(height: 16),
                    const Divider(),
                    const SizedBox(height: 16),
                    const Text(
                      "Descripción",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight
                            .bold, // Aquí el argumento nombrado es correcto
                      ),
                      // style: TextStyle(fontSize: 18, FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: Text(
                        descripcion.isNotEmpty
                            ? descripcion
                            : "No hay descripción disponible para esta actividad.",
                        style: TextStyle(
                          fontSize: 16,
                          color:
                              estaCancelada ? Colors.grey[600] : Colors.black87,
                          fontStyle: descripcion.isNotEmpty
                              ? FontStyle.normal
                              : FontStyle.italic,
                        ),
                      ),
                    ),

                    // Botón único para habilitar/deshabilitar calificación (solo visible para superAdmin)
                    if (_isSuperAdmin && !estaCancelada)
                      Padding(
                        padding: const EdgeInsets.only(top: 24.0),
                        child: Center(
                          child: checkAsistencia
                              ? ElevatedButton.icon(
                                  onPressed: _isLoading
                                      ? null
                                      : _deshabilitarCalificacion,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.red,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 20, vertical: 12),
                                    foregroundColor:
                                        Colors.white, // Texto e ícono en blanco
                                  ),
                                  icon: _isLoading
                                      ? const SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: CircularProgressIndicator(
                                            color: Colors.white,
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : const Icon(Icons.cancel,
                                          color: Colors.white),
                                  label: Text(
                                    _isLoading
                                        ? 'Deshabilitando...'
                                        : 'Deshabilitar Asistencia',
                                    style: const TextStyle(
                                        fontSize: 16, color: Colors.white),
                                  ),
                                )
                              : ElevatedButton.icon(
                                  onPressed: _isLoading
                                      ? null
                                      : _habilitarCalificacion,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.green,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 20, vertical: 12),
                                    foregroundColor:
                                        Colors.white, // Texto e ícono en blanco
                                  ),
                                  icon: _isLoading
                                      ? const SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: CircularProgressIndicator(
                                            color: Colors.white,
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : const Icon(Icons.check_circle,
                                          color: Colors.white),
                                  label: Text(
                                    _isLoading
                                        ? 'Habilitando...'
                                        : 'Habilitar Asistencia',
                                    style: const TextStyle(
                                        fontSize: 16, color: Colors.white),
                                  ),
                                ),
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
  }

  Widget _infoTile(String label, String value, bool estaCancelada) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: estaCancelada ? Colors.grey[700] : Colors.black,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: estaCancelada ? Colors.grey[700] : Colors.deepPurple,
              // Texto tachado si está cancelada
              decoration: estaCancelada
                  ? TextDecoration.lineThrough
                  : TextDecoration.none,
            ),
          ),
        ],
      ),
    );
  }
}

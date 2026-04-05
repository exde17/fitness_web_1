// ignore_for_file: use_build_context_synchronously

import 'dart:convert';
import 'package:fitness/utils/customDrawer.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import '../utils/config.dart';
import '../auth/auth_service.dart';

class CrearEventoScreen extends StatefulWidget {
  const CrearEventoScreen({super.key});

  @override
  State<CrearEventoScreen> createState() => _CrearEventoScreenState();
}

class _CrearEventoScreenState extends State<CrearEventoScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nombreController = TextEditingController();
  final _descripcionController = TextEditingController();
  
  List<Map<String, dynamic>> _parques = [];
  String? _selectedParqueId;
  DateTime _selectedFecha = DateTime.now();
  TimeOfDay _selectedHora = TimeOfDay.now();
  
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _fetchParques();
  }

  @override
  void dispose() {
    _nombreController.dispose();
    _descripcionController.dispose();
    super.dispose();
  }

  Future<void> _fetchParques() async {
    setState(() {
      _isLoading = true;
    });
    
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      final response = await http.get(
        Uri.parse('${GlobalConfig.apiHost}/parque'),
        headers: {'Authorization': 'Bearer $token'},
      );

      setState(() {
        _isLoading = false;
      });

      if (response.statusCode == 200 || response.statusCode == 201) {
        setState(() {
          _parques = List<Map<String, dynamic>>.from(json.decode(response.body));
        });
        logger.d('Parques cargados: ${_parques.length}');
      } else {
        _showError('Error al obtener parques');
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      _showError('Error de conexión: $e');
    }
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedFecha,
      firstDate: DateTime.now(),
      lastDate: DateTime(2030),
      locale: const Locale('es', 'ES'), // Configurar el idioma a español
    );
    if (picked != null && picked != _selectedFecha) {
      setState(() {
        _selectedFecha = picked;
      });
    }
  }

  Future<void> _selectTime(BuildContext context) async {
    // Valores iniciales
    final now = _selectedHora;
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
              title: const Text('Seleccionar Hora', style: TextStyle(color: Colors.deepPurple)),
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
                  child: const Text('Aceptar', style: TextStyle(color: Colors.deepPurple)),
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
      if (value != null) {
        setState(() {
          _selectedHora = value;
        });
      }
    });
  }

  // Función para formatear la hora en formato AM/PM
  String _formatearHora(TimeOfDay hora) {
    final int hourIn12HourFormat = hora.hourOfPeriod == 0 ? 12 : hora.hourOfPeriod;
    final String period = hora.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hourIn12HourFormat:${hora.minute.toString().padLeft(2, '0')} $period';
  }

  Future<void> _crearEvento() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    
    if (_selectedParqueId == null) {
      _showError('Por favor selecciona un lugar');
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      // Combinar fecha y hora para crear DateTime
      final fechaHora = DateTime(
        _selectedFecha.year,
        _selectedFecha.month,
        _selectedFecha.day,
        _selectedHora.hour,
        _selectedHora.minute,
      );

      final Map<String, dynamic> payload = {
        "nombre": _nombreController.text,
        "descripcion": _descripcionController.text,
        "lugar": _selectedParqueId,
        "fecha": DateFormat('yyyy-MM-dd').format(_selectedFecha),
        "hora": DateFormat('HH:mm').format(fechaHora),
      };

      logger.d('Payload: $payload');

      final response = await http.post(
        Uri.parse('${GlobalConfig.apiHost}/evento'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: json.encode(payload),
      );

      setState(() {
        _isLoading = false;
      });

      if (response.statusCode == 200 || response.statusCode == 201) {
        _showSuccess('Evento creado con éxito');
        // Limpiar el formulario
        _nombreController.clear();
        _descripcionController.clear();
        setState(() {
          _selectedParqueId = null;
          _selectedFecha = DateTime.now();
          _selectedHora = TimeOfDay.now();
        });
        // navegar a inicio
        Navigator.pop(context);
        Navigator.pushNamed(context, '/');

      } else {
        _showError('Error al crear evento: ${response.body}');
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      _showError('Error de conexión: $e');
    }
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
      // appBar: AppBar(
      //   title: const Text('Crear Evento'),
      //   centerTitle: true,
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
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  elevation: 4,
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'Información del Evento',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 20),
                        
                        // Nombre del evento
                        TextFormField(
                          controller: _nombreController,
                          decoration: const InputDecoration(
                            labelText: 'Nombre del Evento',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.event),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Por favor ingresa un nombre';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        
                        // Descripción
                        TextFormField(
                          controller: _descripcionController,
                          decoration: const InputDecoration(
                            labelText: 'Descripción',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.description),
                          ),
                          maxLines: 3,
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Por favor ingresa una descripción';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        
                        // Selector de lugar (parque)
                        DropdownButtonFormField<String>(
                          decoration: const InputDecoration(
                            labelText: 'Lugar',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.location_on),
                          ),
                          value: _selectedParqueId,
                          hint: const Text('Selecciona un lugar'),
                          items: _parques.map((parque) {
                            return DropdownMenuItem<String>(
                              value: parque['id'],
                              child: Text(parque['nombre'] ?? 'Sin nombre'),
                            );
                          }).toList(),
                          onChanged: (value) {
                            setState(() {
                              _selectedParqueId = value;
                            });
                          },
                        ),
                        const SizedBox(height: 16),
                        
                        // Selector de fecha
                        InkWell(
                          onTap: () => _selectDate(context),
                          child: InputDecorator(
                            decoration: const InputDecoration(
                              labelText: 'Fecha',
                              border: OutlineInputBorder(),
                              prefixIcon: Icon(Icons.calendar_today),
                            ),
                            child: Text(
                              DateFormat('dd/MM/yyyy').format(_selectedFecha),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        
                        // Selector de hora
                        InkWell(
                          onTap: () => _selectTime(context),
                          child: InputDecorator(
                            decoration: const InputDecoration(
                              labelText: 'Hora',
                              border: OutlineInputBorder(),
                              prefixIcon: Icon(Icons.access_time),
                            ),
                            child: Text(
                              _formatearHora(_selectedHora),
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                        
                        // Botón para crear evento
                        ElevatedButton.icon(
                          onPressed: _isLoading ? null : _crearEvento,
                          icon: const Icon(Icons.add_circle),
                          label: _isLoading
                              ? const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    ),
                                    SizedBox(width: 10),
                                    Text('Creando...'),
                                  ],
                                )
                              : const Text('Crear Evento'),
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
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
}

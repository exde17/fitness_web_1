
// ignore_for_file: use_build_context_synchronously

import 'dart:convert';
import 'package:fitness/auth/auth_service.dart';
import 'package:fitness/utils/config.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart'; // Importar para formatear fechas
// import 'package:font_awesome_flutter/font_awesome_flutter.dart'; // Librería de íconos
import 'package:flutter_localizations/flutter_localizations.dart'; // Importar localización
// import 'package:flutter_datetime_picker_plus/flutter_datetime_picker_plus.dart' as picker; // Importar con prefijo

class CrearActividadScreen extends StatefulWidget {
  const CrearActividadScreen({super.key});

  @override
  State<CrearActividadScreen> createState() => _CrearActividadScreenState();
}

class _CrearActividadScreenState extends State<CrearActividadScreen> {
  // final TextEditingController _nombreController = TextEditingController();
  final TextEditingController _descripcionController = TextEditingController(); // Controlador para descripción
  DateTime? _selectedFecha;
  TimeOfDay? _selectedHora;
  String? _selectedMonitorId;
  String? _selectedParqueId;
  String? _selectedTipoActividadId;
  List<Map<String, dynamic>> _monitores = [];
  List<Map<String, dynamic>> _parques = [];
  List<Map<String, dynamic>> _tipoActividades = [];
  bool _isSuperAdmin = false;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _checkUserRole();
    _fetchParques();
    _fetchTipoActividades();
  }

  @override
  void dispose() {
    _descripcionController.dispose(); // Liberar recursos del controlador
    super.dispose();
  }

  Future<void> _checkUserRole() async {
    final prefs = await SharedPreferences.getInstance();
    final List<dynamic> roles = json.decode(prefs.getString('role') ?? '[]');
    setState(() {
      _isSuperAdmin = roles.contains('superAdmin');
    });

    if (_isSuperAdmin) {
      _fetchMonitores();
    }
  }

  Future<void> _fetchMonitores() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    final response = await http.get(
      Uri.parse('${GlobalConfig.apiHost}/auth/monitor'),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final List<dynamic> data = json.decode(response.body);
      logger.i('Monitores obtenidos: $data');

      if (data.isEmpty) {
        _showError('No hay monitores disponibles');
        return;
      }

      setState(() {
        _monitores = data
            .whereType<Map<String, dynamic>>() // Filtrar solo objetos válidos
            .map((monitor) => {
                  'id': monitor['id'].toString(),
                  'nombre': (monitor['datosGenerales'] as List).isNotEmpty 
                      ? (monitor['datosGenerales'][0]['name'] ?? 'Sin nombre') 
                      : 'Sin nombre',
                })
            .toList();
      });

      if (_monitores.isEmpty) {
        _showError('No hay monitores disponibles');
      }
    } else {
      logger.e('Error al obtener monitores: ${response.statusCode} - ${response.body}');
      _showError('Error al obtener monitores');
    }
  } catch (e) {
    logger.e('Error en _fetchMonitores(): $e');
    _showError('Error de conexión');
  }
}



  Future<void> _fetchParques() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      final response = await http.get(
        Uri.parse('${GlobalConfig.apiHost}/parque'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        setState(() {
          _parques = List<Map<String, dynamic>>.from(json.decode(response.body));
        });
      } else {
        _showError('Error al obtener parques');
      }
    } catch (e) {
      _showError('Error de conexión');
    }
  }

  Future<void> _fetchTipoActividades() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      final response = await http.get(
        Uri.parse('${GlobalConfig.apiHost}/tipo-actividad'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        setState(() {
          _tipoActividades = List<Map<String, dynamic>>.from(json.decode(response.body));
        });
      } else {
        _showError('Error al obtener tipos de actividad');
      }
    } catch (e) {
      _showError('Error de conexión');
    }
  }

  Future<void> _seleccionarFecha() async {
    DateTime? fechaSeleccionada = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2023),
      lastDate: DateTime(2030),
      locale: const Locale('es', 'ES'), // Configurar el idioma a español
    );

    if (fechaSeleccionada != null) {
      setState(() {
        _selectedFecha = fechaSeleccionada;
      });
    }
  }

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

  // Función para formatear la fecha sin hora
  String _formatearFecha(DateTime fecha) {
    final DateFormat formatter = DateFormat('dd/MM/yyyy', 'es');
    return formatter.format(fecha);
  }

  // Función para formatear la hora en formato AM/PM
  String _formatearHora(TimeOfDay hora) {
    final int hourIn12HourFormat = hora.hourOfPeriod == 0 ? 12 : hora.hourOfPeriod;
    final String period = hora.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hourIn12HourFormat:${hora.minute.toString().padLeft(2, '0')} $period';
  }

  Future<void> _guardarActividad() async {
    // final String nombre = _nombreController.text.trim();
    final String descripcion = _descripcionController.text.trim();

    if (
      // nombre.isEmpty ||
        _selectedFecha == null ||
        _selectedHora == null ||
        _selectedParqueId == null ||
        _selectedTipoActividadId == null ||
        descripcion.isEmpty || // Validar que la descripción no esté vacía
        (_isSuperAdmin && _selectedMonitorId == null)) {
      _showError('Todos los campos son obligatorios');
      return;
    }

    setState(() => _isLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');
      final String endpoint = _isSuperAdmin ? '/actividades/admin' : '/actividades';

      final Map<String, dynamic> payload = {
        // 'nombre': nombre,
        'descripcion': descripcion, // Agregar descripción al payload
        'fecha': _selectedFecha!.toIso8601String(),
        'hora': '${_selectedHora!.hour.toString().padLeft(2, '0')}:${_selectedHora!.minute.toString().padLeft(2, '0')}',
        'parque': _selectedParqueId,
        'tipoActividad': _selectedTipoActividadId,
      };

      if (_isSuperAdmin) {
        payload['user'] = _selectedMonitorId;
      }

      final response = await http.post(
        Uri.parse('${GlobalConfig.apiHost}$endpoint'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: json.encode(payload),
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        // _nombreController.clear();
        _descripcionController.clear(); // Limpiar el campo de descripción
        _selectedFecha = null;
        _selectedHora = null;
        _selectedParqueId = null;
        _selectedMonitorId = null;
        _selectedTipoActividadId = null;

        _showMessage('Actividad creada con éxito');
        Navigator.pushNamed(context, '/lista-actividades');
      } else {
        _showError('No se pudo crear la actividad');
      }
    } catch (e) {
      _showError('Error de conexión');
    } finally {
      setState(() => _isLoading = false);
    }
  }


  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.green),
    );
  }

  void _showError(String error) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(error), backgroundColor: Colors.red),
    );
  }

  @override
  Widget build(BuildContext context) {
    
    return Scaffold(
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
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // TextFormField(
            //   controller: _nombreController,
            //   decoration: const InputDecoration(
            //     labelText: 'Nombre de la Actividad',
            //     prefixIcon: Icon(Icons.event, color: Colors.deepPurple),
            //     border: OutlineInputBorder(),
            //   ),
            // ),
            // const SizedBox(height: 16),
            
            // Campo de descripción
            TextField(
              controller: _descripcionController,
              decoration: const InputDecoration(
                labelText: 'Descripción',
                prefixIcon: Icon(Icons.description, color: Colors.deepPurple),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(12)),
                ),
              ),
              maxLines: 3, // Permitir múltiples líneas para la descripción
            ),
            const SizedBox(height: 16),
            
            ElevatedButton.icon(
              icon: const Icon(Icons.calendar_today, color: Colors.deepPurple),
              label: Text(_selectedFecha == null ? 'Seleccionar Fecha' : 'Fecha: ${_formatearFecha(_selectedFecha!)}'),
              onPressed: _seleccionarFecha,
            ),
            const SizedBox(height: 16),
            
            ElevatedButton.icon(
              icon: const Icon(Icons.access_time, color: Colors.deepPurple),
              label: Text(_selectedHora == null ? 'Seleccionar Hora' : 'Hora: ${_formatearHora(_selectedHora!)}'),
              onPressed: _seleccionarHora,
            ),
            const SizedBox(height: 16),
            
            _buildDropdown(_parques, 'Seleccione un Parque', _selectedParqueId, (value) => setState(() => _selectedParqueId = value), Icons.park),
            const SizedBox(height: 16),
            
            _buildDropdown(_tipoActividades, 'Seleccione Tipo de Actividad', _selectedTipoActividadId, (value) => setState(() => _selectedTipoActividadId = value), Icons.fitness_center),
            const SizedBox(height: 16),
            
            if (_isSuperAdmin) 
              _buildDropdown(_monitores, 'Seleccione un Monitor', _selectedMonitorId, (value) => setState(() => _selectedMonitorId = value), Icons.supervisor_account),
            const SizedBox(height: 16),

            ElevatedButton.icon(
              icon: const Icon(Icons.save, color: Colors.deepPurple),
              label: const Text('Guardar Actividad'),
              onPressed: _isLoading ? null : _guardarActividad,
              // onPressed: _isLoading ? null : () {},
            ),
          ],
        ),
      ),
    );
  }

  // funciones de diseños
  Widget _buildTextField(
    {required TextEditingController controller,
    required String label,
    required IconData icon}) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 16.0), // Espaciado entre campos
    child: TextField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: Colors.deepPurple), // Icono
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12), // Bordes redondeados
        ),
      ),
    ),
  );
}

Widget _buildDropdown(
    List<Map<String, dynamic>> items,
    String label,
    String? selectedValue,
    Function(String?) onChanged,
    IconData icon) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 16.0), // Espaciado entre campos
    child: DropdownButtonFormField<String>(
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: Colors.deepPurple), // Icono
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12), // Bordes redondeados
        ),
      ),
      value: selectedValue,
      items: items.map((item) {
        return DropdownMenuItem<String>(
          value: item['id'].toString(),
          child: Text(item['nombre']),
        );
      }).toList(),
      onChanged: onChanged,
    ),
  );
}

Widget _buildDateButton(String text, VoidCallback onTap) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 16.0),
    child: ElevatedButton.icon(
      onPressed: onTap,
      icon: const Icon(Icons.calendar_today, color: Colors.white),
      label: Text(text),
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.deepPurple, // Color de botón
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        padding: const EdgeInsets.symmetric(vertical: 14),
      ),
    ),
  );
}

Widget _buildTimeButton(String text, VoidCallback onTap) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 16.0),
    child: ElevatedButton.icon(
      onPressed: onTap,
      icon: const Icon(Icons.access_time, color: Colors.white),
      label: Text(text),
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.deepPurple, // Color de botón
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        padding: const EdgeInsets.symmetric(vertical: 14),
      ),
    ),
  );
}
}


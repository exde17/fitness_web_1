import 'dart:convert';
import 'dart:async';
import 'package:intl/intl.dart';
import 'package:fitness/auth/auth_service.dart';
import 'package:fitness/utils/config.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
// import '../config/global_config.dart';

class RegistroAsistenciaScreen extends StatefulWidget {
  const RegistroAsistenciaScreen({super.key});

  @override
  State<RegistroAsistenciaScreen> createState() => _RegistroAsistenciaScreenState();
}

class _RegistroAsistenciaScreenState extends State<RegistroAsistenciaScreen> {
  final TextEditingController _documentoController = TextEditingController();
  List<Map<String, dynamic>> _eventos = [];
  List<Map<String, dynamic>> _personasFiltradas = [];
  String? _selectedEventoId;
  String? _selectedEventoNombre;
  String? _selectedPersonaId;
  String? _selectedPersonaDocumento;
  String? _selectedPersonaNombre;
  bool _isLoading = false;
  bool _isSearching = false;
  bool _hayActividadesFueraDeRango = false;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _fetchEventos();
    _documentoController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _documentoController.removeListener(_onSearchChanged);
    _documentoController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onSearchChanged() {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      if (_documentoController.text.length >= 3) {
        _buscarPersonas(_documentoController.text);
      } else {
        setState(() {
          _personasFiltradas = [];
          _selectedPersonaId = null;
          _selectedPersonaDocumento = null;
          _selectedPersonaNombre = null;
        });
      }
    });
  }
  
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

  Future<void> _buscarPersonas(String documento) async {
    if (documento.isEmpty) return;

    setState(() {
      _isSearching = true;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');
      
      final response = await http.get(
        Uri.parse('${GlobalConfig.apiHost}/datos-generales?documentNumber=$documento'),
        headers: {'Authorization': 'Bearer $token'},
      );
      
      setState(() {
        _isSearching = false;
      });
      
      if (response.statusCode == 200|| response.statusCode == 201) {
        final List<dynamic> data = json.decode(response.body);
        logger.d('Personas encontradas: ${data.length}');
        
        setState(() {
          _personasFiltradas = List<Map<String, dynamic>>.from(data);
        });
      } else {
        logger.e('Error al buscar personas: ${response.statusCode}');
        setState(() {
          _personasFiltradas = [];
        });
      }
    } catch (e) {
      logger.e('Error de conexión al buscar personas: $e');
      setState(() {
        _isSearching = false;
        _personasFiltradas = [];
      });
    }
  }

  List<Map<String, dynamic>> _filtrarActividadesPorHorario(List<Map<String, dynamic>> actividades) {
    final ahora = DateTime.now();
    List<Map<String, dynamic>> actividadesFiltradas = [];
    bool hayFueraDeRango = false;

    for (final actividad in actividades) {
      final String horaActividadStr = actividad['hora'] ?? '';
      final bool checkAsistencia = actividad['checkAsistencia'] == true;

      // Parsear la hora de la actividad (asumiendo formato "HH:mm" o "HH:mm:ss")
      DateTime? horaActividad;
      try {
        final fechaHoy = DateTime(ahora.year, ahora.month, ahora.day);
        final partes = horaActividadStr.split(':');
        if (partes.length >= 2) {
          horaActividad = DateTime(
            fechaHoy.year,
            fechaHoy.month,
            fechaHoy.day,
            int.parse(partes[0]),
            int.parse(partes[1]),
          );
        }
      } catch (_) {
        horaActividad = null;
      }

      if (checkAsistencia) {
        // Siempre mostrar si checkAsistencia es true
        actividadesFiltradas.add(actividad);
      } else if (horaActividad != null) {
        final inicio = horaActividad.subtract(const Duration(minutes: 30));
        final fin = horaActividad.add(const Duration(hours: 1));
        if (ahora.isAfter(inicio) && ahora.isBefore(fin)) {
          actividadesFiltradas.add(actividad);
        } else {
          hayFueraDeRango = true;
        }
      } else {
        // Si no se puede parsear la hora, no mostrar la actividad
        hayFueraDeRango = true;
      }
    }

    // Actualizar el estado para saber si hay actividades fuera de rango
    setState(() {
      _hayActividadesFueraDeRango = hayFueraDeRango && actividadesFiltradas.isEmpty;
    });

    return actividadesFiltradas;
  }

  Future<void> _fetchEventos() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');
      
      final response = await http.get(
        Uri.parse('${GlobalConfig.apiHost}/actividades/asistencia-dia'),
        headers: {'Authorization': 'Bearer $token'},
      );
      
      if (response.statusCode == 200 || response.statusCode == 201) {
        logger.d('Eventos: ${response.body}');
        
        // Obtener todas las actividades
        final todasLasActividades = List<Map<String, dynamic>>.from(json.decode(response.body));
        
        // Filtrar actividades por horario y checkAsistencia
        final actividadesFiltradas = _filtrarActividadesPorHorario(todasLasActividades);
        
        setState(() {
          _eventos = actividadesFiltradas;
          _isLoading = false;
        });
        
        // Mostrar mensaje si hay actividades fuera de rango y ninguna disponible
        if (_hayActividadesFueraDeRango && mounted) {
          Future.delayed(Duration.zero, () {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'No hay actividades habilitadas en este horario. '
                  'Si necesitas registrar asistencia, comunícate con el administrador para que habilite la asistencia.',
                ),
                backgroundColor: Colors.orange,
                duration: Duration(seconds: 6),
              ),
            );
          });
        }
        
        // Depuración: Mostrar los IDs de las actividades
        for (var evento in _eventos) {
          logger.d(evento['id']);
          logger.d('Evento ID: ${evento['id']}, Nombre: ${evento['tipoActividad']['nombre']}');
        }
      } else {
        setState(() {
          _isLoading = false;
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Error al obtener eventos')),
          );
        }
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error de conexión: $e')),
        );
      }
    }
  }

  void _seleccionarPersona(Map<String, dynamic> persona) {
    setState(() {
      _selectedPersonaId = persona['id'];
      _selectedPersonaDocumento = persona['documentNumber'];
      _selectedPersonaNombre = persona['name'];
      _documentoController.text = persona['documentNumber'];
      _personasFiltradas = []; // Limpiar resultados después de seleccionar
    });
  }

  Future<void> _registrarAsistencia() async {
    // Verificar si se ha seleccionado un evento
    if (_selectedEventoId == null || _selectedEventoId!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecciona una acatividad primero')),
      );
      return;
    }

    // Verificar si se ha ingresado un documento
    String documento = _documentoController.text.trim();
    if (documento.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ingresa un número de documento')),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');
      
      // Usar el documento seleccionado o el texto ingresado manualmente
      final documentoAEnviar = _selectedPersonaDocumento ?? documento;
      
      final Map<String, dynamic> payload = {
        "actividad": _selectedEventoId,
        "documento": documentoAEnviar
      };
      
      // Depuración: Mostrar el payload
      logger.d('Payload: $payload');
      
      final response = await http.post(
        Uri.parse('${GlobalConfig.apiHost}/asistencia'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: json.encode(payload),
      );
      
      setState(() {
        _isLoading = false;
      });
      
      // Depuración: Mostrar la respuesta
      logger.d('Respuesta: ${response.statusCode}, ${response.body}');
      
      if (response.statusCode == 200 || response.statusCode == 201) {
        // Limpiar campos después de un registro exitoso
        setState(() {
          _documentoController.clear();
          _selectedPersonaId = null;
          _selectedPersonaDocumento = null;
          _selectedPersonaNombre = null;
        });
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('✅ ${response.body}'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('❌ Error al registrar asistencia: ${response.body}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('⚠️ Error de conexión: $e'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // appBar: AppBar(
      //   title: const Text('Registro de Asistencia'),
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
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Card(
            elevation: 4,
            margin: const EdgeInsets.all(8),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Registro de Asistencia',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 20),
                  
                  // Selector de actividades
                  if (_eventos.isEmpty)
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Text(
                          _hayActividadesFueraDeRango
                              ? "No hay actividades habilitadas en este horario"
                              : "No hay actividades disponibles para hoy",
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: _hayActividadesFueraDeRango ? Colors.orange : Colors.grey[700],
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    )
                  else
                    DropdownButtonFormField<String>(
                      decoration: const InputDecoration(
                        labelText: 'Selecciona una actividad',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.event),
                      ),
                      value: _selectedEventoId,
                      hint: const Text("Selecciona una actividad"),
                      isExpanded: true, // Permite que el dropdown use todo el ancho disponible
                      // Builder para el item seleccionado (solo muestra el nombre de la actividad)
                      selectedItemBuilder: (BuildContext context) {
                        return _eventos.map<Widget>((evento) {
                          return Text(
                            evento['tipoActividad']['nombre'] ?? 'Sin nombre',
                            overflow: TextOverflow.ellipsis,
                          );
                        }).toList();
                      },
                      // Items del dropdown (muestra información detallada)
                      items: _eventos.map((evento) {
                        // Extraer información adicional
                        final actividadNombre = evento['tipoActividad']['nombre'] ?? 'Sin nombre';
                        final parqueNombre = evento['parque']['nombre'] ?? 'Sin parque';
                        
                        // Acceder de forma segura a datosGenerales
                        String creadorNombre = 'Sin nombre';
                        if (evento['user'] != null) {
                          final datosGenerales = evento['user']['datosGenerales'];
                          if (datosGenerales != null && datosGenerales is List && datosGenerales.isNotEmpty) {
                            creadorNombre = datosGenerales[0]['name'] ?? 'Sin nombre';
                          }
                        }
                        
                        final fecha = evento['fecha'] ?? 'Sin fecha';
                        final hora = evento['hora'] ?? 'Sin hora';
                        
                        // Formatear fecha y hora para mejor visualización
                        String fechaFormateada = fecha;
                        try {
                          final fechaObj = DateTime.parse(fecha);
                          fechaFormateada = "${fechaObj.day}/${fechaObj.month}/${fechaObj.year}";
                        } catch (e) {
                          // Mantener el formato original si hay error
                        }
                        
                        return DropdownMenuItem<String>(
                          value: evento['id'],
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                actividadNombre,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  const Icon(Icons.location_on, size: 14, color: Colors.blue),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      parqueNombre,
                                      style: const TextStyle(fontSize: 12),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Row(
                                children: [
                                  const Icon(Icons.person, size: 14, color: Colors.green),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      "Monitor: $creadorNombre",
                                      style: const TextStyle(fontSize: 12),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Row(
                                children: [
                                  const Icon(Icons.calendar_today, size: 14, color: Colors.orange),
                                  const SizedBox(width: 4),
                                  Text(
                                    "$fechaFormateada - ${_formatearHoraAmPm(hora)}",
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ],
                              ),
                              const Divider(),
                            ],
                          ),
                        );
                      }).toList(),
                      onChanged: (value) {
                        // Depuración: Verificar el valor seleccionado
                        logger.d('Valor seleccionado: $value');
                        
                        if (value != null) {
                          setState(() {
                            _selectedEventoId = value;
                            // Obtener el nombre correcto de la actividad seleccionada
                            final selectedEvento = _eventos.firstWhere(
                              (evento) => evento['id'] == value,
                              orElse: () => {'tipoActividad': {'nombre': 'Desconocido'}}
                            );
                            _selectedEventoNombre = selectedEvento['tipoActividad']['nombre'];
                            
                            // Depuración: Verificar el nombre seleccionado
                            logger.d('Nombre seleccionado: $_selectedEventoNombre');
                          });
                        }
                      },
                    ),
                  
                  const SizedBox(height: 16),
                  
                  // Campo para buscar persona por documento
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextField(
                        controller: _documentoController,
                        decoration: InputDecoration(
                          labelText: 'Número de Documento',
                          hintText: 'Ingresa el número de documento',
                          border: const OutlineInputBorder(),
                          prefixIcon: const Icon(Icons.person),
                          suffixIcon: _isSearching 
                              ? const SizedBox(
                                  width: 20, 
                                  height: 20, 
                                  child: CircularProgressIndicator(strokeWidth: 2)
                                )
                              : _documentoController.text.isNotEmpty
                                  ? IconButton(
                                      icon: const Icon(Icons.clear),
                                      onPressed: () {
                                        setState(() {
                                          _documentoController.clear();
                                          _personasFiltradas = [];
                                          _selectedPersonaId = null;
                                          _selectedPersonaDocumento = null;
                                          _selectedPersonaNombre = null;
                                        });
                                      },
                                    )
                                  : null,
                        ),
                        keyboardType: TextInputType.number,
                      ),
                      
                      // Resultados de la búsqueda
                      if (_personasFiltradas.isNotEmpty)
                        Container(
                          margin: const EdgeInsets.only(top: 4),
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.grey.shade300),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          constraints: const BoxConstraints(maxHeight: 200),
                          child: ListView.builder(
                            shrinkWrap: true,
                            itemCount: _personasFiltradas.length,
                            itemBuilder: (context, index) {
                              final persona = _personasFiltradas[index];
                              return ListTile(
                                title: Text(persona['name'] ?? 'Sin nombre'),
                                subtitle: Text('${persona['documentType'] ?? 'Doc'}: ${persona['documentNumber']}'),
                                onTap: () => _seleccionarPersona(persona),
                              );
                            },
                          ),
                        ),
                        
                      // Mostrar la persona seleccionada
                      if (_selectedPersonaNombre != null && _personasFiltradas.isEmpty)
                        Container(
                          margin: const EdgeInsets.only(top: 8),
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.green.shade50,
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(color: Colors.green.shade200),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.check_circle, color: Colors.green),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Persona seleccionada:',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey.shade700,
                                      ),
                                    ),
                                    Text(
                                      _selectedPersonaNombre!,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.close, size: 18),
                                onPressed: () {
                                  setState(() {
                                    _selectedPersonaId = null;
                                    _selectedPersonaDocumento = null;
                                    _selectedPersonaNombre = null;
                                    _documentoController.clear();
                                  });
                                },
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                  
                  const SizedBox(height: 20),
                  
                  // Botón para registrar asistencia
                  ElevatedButton.icon(
                    onPressed: _isLoading ? null : _registrarAsistencia,
                    icon: const Icon(Icons.check_circle),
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
                              Text('Procesando...'),
                            ],
                          )
                        : const Text('Registrar Asistencia'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                  
                  if (_selectedEventoNombre != null) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade50,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'Actividad seleccionada: $_selectedEventoNombre',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                  
                  const SizedBox(height: 10),
                  
                  // Botón para refrescar la lista de eventos
                  TextButton.icon(
                    onPressed: _isLoading ? null : _fetchEventos,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Actualizar lista de actividades'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

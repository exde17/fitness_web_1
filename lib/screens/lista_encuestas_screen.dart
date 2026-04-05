// ignore_for_file: use_build_context_synchronously

import 'dart:convert';
import 'package:fitness/utils/customDrawer.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../utils/config.dart';
import '../auth/auth_service.dart';
import 'estadisticas_encuesta_screen.dart';

class ListaEncuestasScreen extends StatefulWidget {
  const ListaEncuestasScreen({super.key});

  @override
  State<ListaEncuestasScreen> createState() => _ListaEncuestasScreenState();
}

class _ListaEncuestasScreenState extends State<ListaEncuestasScreen> {
  List<String> _roles = [];
  List<Map<String, dynamic>> _encuestas = [];
  bool _isLoading = false;
  String? _userRole;

  @override
  void initState() {
    super.initState();
    _fetchEncuestas();
    _loadUserRole();
    // _getUserRole();
  }

  // Future<void> _getUserRole() async {
  //   final prefs = await SharedPreferences.getInstance();
  //   setState(() {
  //     _userRole = prefs.getString('userRole');
  //   });
  // }
   Future<void> _loadUserRole() async {
    final prefs = await SharedPreferences.getInstance();
    final String? roleString = prefs.getString('role');

    if (roleString != null) {
      setState(() {
        _roles = List<String>.from(json.decode(roleString));
      });
    }
  }

  bool _isMonitor() {
    return _roles.contains('monitor');
  }

  bool _superAdmin() {
    return _roles.contains('superAdmin');
  }

  bool _medico() {
    return _roles.contains('medico');
  }

  Future<void> _fetchEncuestas() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      final response = await http.get(
        Uri.parse('${GlobalConfig.apiHost}/encuesta-google'),
        headers: {'Authorization': 'Bearer $token'},
      );

      setState(() {
        _isLoading = false;
      });

      if (response.statusCode == 200 || response.statusCode == 201) {
        final List<dynamic> encuestasData = json.decode(response.body);
        
        // Filtrar solo encuestas vigentes
        final DateTime now = DateTime.now();
        setState(() {
          _encuestas = encuestasData.where((encuesta) {
            try {
              final DateTime fechaFin = DateTime.parse(encuesta['fechaFin']);
              return fechaFin.isAfter(now);
            } catch (e) {
              return false;
            }
          }).map((e) => Map<String, dynamic>.from(e)).toList();
        });
        
        logger.d('Encuestas vigentes cargadas: ${_encuestas.length}');
      } else {
        _showError('Error al obtener encuestas');
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      _showError('Error de conexión: $e');
    }
  }

  Future<void> _abrirEncuesta(String url, String encuestaId) async {
    try {
      // Primero intentar registrar el acceso a la encuesta
      final bool puedeResponder = await _registrarAccesoEncuesta(encuestaId);
      
      if (!puedeResponder) {
        // Si ya respondió la encuesta, mostrar mensaje y no abrir
        return;
      }

      // Si puede responder, proceder a abrir la URL
      String urlCompleta = url.trim();
      
      // Asegurar que la URL tenga protocolo
      if (!urlCompleta.startsWith('http://') && !urlCompleta.startsWith('https://')) {
        urlCompleta = 'https://$urlCompleta';
      }
      
      logger.d('Intentando abrir URL: $urlCompleta');
      
      final Uri uri = Uri.parse(urlCompleta);
      
      // Intentar abrir con diferentes métodos
      bool success = false;
      
      // Método 1: Verificar si puede lanzarse
      try {
        if (await canLaunchUrl(uri)) {
          success = await launchUrl(
            uri,
            mode: LaunchMode.externalApplication,
          );
          logger.d('Resultado launchUrl externalApplication: $success');
        }
      } catch (e) {
        logger.w('Error con canLaunchUrl/launchUrl: $e');
      }
      
      // Método 2: Si falla, intentar con platformDefault
      if (!success) {
        try {
          success = await launchUrl(
            uri,
            mode: LaunchMode.platformDefault,
          );
          logger.d('Resultado launchUrl platformDefault: $success');
        } catch (e) {
          logger.w('Error con platformDefault: $e');
        }
      }
      
      // Método 3: Si falla, intentar forzar apertura
      if (!success) {
        try {
          success = await launchUrl(uri);
          logger.d('Resultado launchUrl simple: $success');
        } catch (e) {
          logger.w('Error con launchUrl simple: $e');
        }
      }
      
      // Si todo falla, mostrar diálogo con opciones
      if (!success) {
        logger.w('Todos los métodos fallaron, mostrando diálogo');
        _mostrarDialogoURL(urlCompleta);
      }
    } catch (e) {
      logger.e('Error general al abrir la encuesta: $e');
      _mostrarDialogoURL(url);
    }
  }

  // Nueva función para registrar el acceso a la encuesta
  Future<bool> _registrarAccesoEncuesta(String encuestaId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      final Map<String, dynamic> payload = {
        "encuesta": encuestaId,
      };

      logger.d('Registrando acceso a encuesta $encuestaId con payload: $payload');

      final response = await http.post(
        Uri.parse('${GlobalConfig.apiHost}/historial-encuesta-google'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: json.encode(payload),
      );

      logger.d('Respuesta registro encuesta: ${response.statusCode}');
      logger.d('Body respuesta: ${response.body}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        // Usuario puede responder la encuesta
        final responseData = json.decode(response.body);
        logger.d('Historial creado exitosamente: ${responseData['id']}');
        
        _showSuccess('Acceso registrado. Puedes proceder a responder la encuesta.');
        return true;
        
      } else if (response.statusCode == 500) {
        // Usuario ya respondió la encuesta
        final errorData = json.decode(response.body);
        final String mensaje = errorData['message'] ?? 'Ya respondiste esta encuesta';
        
        _mostrarDialogoEncuestaRespondida(mensaje);
        return false;
        
      } else {
        // Otro tipo de error
        _showError('Error al acceder a la encuesta: ${response.body}');
        return false;
      }
    } catch (e) {
      logger.e('Error al registrar acceso a encuesta: $e');
      _showError('Error de conexión al registrar acceso: $e');
      return false;
    }
  }

  // Nueva función para mostrar diálogo cuando ya respondió la encuesta
  void _mostrarDialogoEncuestaRespondida(String mensaje) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.info, color: Colors.orange),
              SizedBox(width: 8),
              Text('Encuesta ya respondida'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.check_circle_outline,
                size: 64,
                color: Colors.green,
              ),
              const SizedBox(height: 16),
              Text(
                mensaje,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 8),
              const Text(
                '¡Gracias por tu participación!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
                foregroundColor: Colors.white,
              ),
              child: const Text('Entendido'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _editarEncuesta(Map<String, dynamic> encuesta) async {
    final TextEditingController nombreController = 
        TextEditingController(text: encuesta['nombre'] ?? '');
    final TextEditingController descripcionController = 
        TextEditingController(text: encuesta['descripcion'] ?? '');
    final TextEditingController rutaController = 
        TextEditingController(text: encuesta['rutaEncuesta'] ?? '');
    
    DateTime selectedFecha;
    try {
      selectedFecha = DateTime.parse(encuesta['fechaFin']);
    } catch (e) {
      selectedFecha = DateTime.now().add(const Duration(days: 7));
    }

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Row(
                children: [
                  Icon(Icons.edit, color: Colors.orange),
                  SizedBox(width: 8),
                  Text('Editar Encuesta'),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Nombre
                    TextFormField(
                      controller: nombreController,
                      decoration: const InputDecoration(
                        labelText: 'Nombre de la Encuesta *',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.poll),
                      ),
                    ),
                    const SizedBox(height: 16),
                    
                    // Descripción
                    TextFormField(
                      controller: descripcionController,
                      decoration: const InputDecoration(
                        labelText: 'Descripción (opcional)',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.description),
                      ),
                      maxLines: 3,
                    ),
                    const SizedBox(height: 16),
                    
                    // URL
                    TextFormField(
                      controller: rutaController,
                      decoration: const InputDecoration(
                        labelText: 'URL de Google Forms *',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.link),
                      ),
                    ),
                    const SizedBox(height: 16),
                    
                    // Fecha
                    InkWell(
                      onTap: () async {
                        final DateTime? picked = await showDatePicker(
                          context: context,
                          initialDate: selectedFecha,
                          firstDate: DateTime.now(),
                          lastDate: DateTime(2030),
                          locale: const Locale('es', 'ES'),
                        );
                        if (picked != null) {
                          setDialogState(() {
                            selectedFecha = picked;
                          });
                        }
                      },
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Fecha de finalización *',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.event_available),
                        ),
                        child: Text(
                          DateFormat('dd/MM/yyyy').format(selectedFecha),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  child: const Text('Cancelar'),
                  onPressed: () => Navigator.of(context).pop(),
                ),
                ElevatedButton(
                  onPressed: () async {
                    if (nombreController.text.isEmpty || rutaController.text.isEmpty) {
                      _showError('El nombre y la URL son obligatorios');
                      return;
                    }
                    
                    Navigator.of(context).pop();
                    await _actualizarEncuesta(
                      encuesta['id'],
                      nombreController.text,
                      descripcionController.text,
                      rutaController.text,
                      selectedFecha,
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange,
                    foregroundColor: Colors.white,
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

  Future<void> _actualizarEncuesta(
    String id,
    String nombre,
    String descripcion,
    String rutaEncuesta,
    DateTime fechaFin,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      final Map<String, dynamic> payload = {
        "nombre": nombre,
        "descripcion": descripcion.isEmpty ? null : descripcion,
        "rutaEncuesta": rutaEncuesta,
        "fechaFin": DateFormat('yyyy-MM-dd').format(fechaFin),
      };

      logger.d('Actualizando encuesta $id con payload: $payload');

      final response = await http.patch(
        Uri.parse('${GlobalConfig.apiHost}/encuesta-google/$id'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: json.encode(payload),
      );

      if (response.statusCode == 200 || response.statusCode == 204) {
        _showSuccess('Encuesta actualizada con éxito');
        _fetchEncuestas(); // Recargar la lista
      } else {
        _showError('Error al actualizar encuesta: ${response.body}');
      }
    } catch (e) {
      _showError('Error de conexión: $e');
    }
  }

  Future<void> _eliminarEncuesta(String id) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      logger.d('Eliminando encuesta con ID: $id');

      final response = await http.delete(
        Uri.parse('${GlobalConfig.apiHost}/encuesta-google/$id'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      logger.d('Respuesta de eliminación: ${response.statusCode}');

      if (response.statusCode == 200 || response.statusCode == 204) {
        _showSuccess('Encuesta eliminada con éxito');
        _fetchEncuestas(); // Recargar la lista
      } else {
        _showError('Error al eliminar encuesta: ${response.body}');
      }
    } catch (e) {
      _showError('Error de conexión: $e');
    }
  }

  void _mostrarDialogoEliminar(String id, String nombre) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.warning, color: Colors.red),
              SizedBox(width: 8),
              Text('Confirmar eliminación'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('¿Estás seguro de que deseas eliminar la encuesta:'),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.red[50],
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: Colors.red[200]!),
                ),
                child: Text(
                  '"$nombre"',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Esta acción no se puede deshacer.',
                style: TextStyle(
                  color: Colors.grey,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              child: const Text('Cancelar'),
              onPressed: () => Navigator.of(context).pop(),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                _eliminarEncuesta(id);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: const Text('Eliminar'),
            ),
          ],
        );
      },
    );
  }

  String _formatearFecha(String fecha) {
    try {
      final DateTime fechaDateTime = DateTime.parse(fecha);
      return DateFormat('dd/MM/yyyy').format(fechaDateTime);
    } catch (e) {
      return fecha;
    }
  }

  int _diasRestantes(String fechaFin) {
    try {
      final DateTime fechaFinDateTime = DateTime.parse(fechaFin);
      final DateTime now = DateTime.now();
      return fechaFinDateTime.difference(now).inDays;
    } catch (e) {
      return 0;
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

  // Actualizar la función _mostrarDialogoURL para incluir el ID de encuesta
  void _mostrarDialogoURL(String url, [String? encuestaId]) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.open_in_browser, color: Colors.blue),
              SizedBox(width: 8),
              Text('Abrir Encuesta'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'No se pudo abrir automáticamente la encuesta. Esto puede ser normal en emuladores.',
                style: TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 16),
              const Text(
                'URL de la encuesta:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.blue[200]!),
                ),
                child: SelectableText(
                  url,
                  style: const TextStyle(
                    fontSize: 13,
                    fontFamily: 'monospace',
                    color: Colors.blue,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.green[50],
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: Colors.green[200]!),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.check_circle, size: 16, color: Colors.green),
                    SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        'Tu acceso ya fue registrado. Puedes responder la encuesta.',
                        style: TextStyle(fontSize: 12, color: Colors.green),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              const Row(
                children: [
                  Icon(Icons.info_outline, size: 16, color: Colors.grey),
                  SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      'Mantén presionado para seleccionar y copiar la URL',
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton.icon(
              icon: const Icon(Icons.content_copy, size: 18),
              label: const Text('Copiar URL'),
              onPressed: () {
                Navigator.of(context).pop();
                _showSuccess('URL copiada. Pégala en tu navegador.');
              },
            ),
            TextButton(
              child: const Text('Cerrar'),
              onPressed: () => Navigator.of(context).pop(),
            ),
            ElevatedButton.icon(
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('Reintentar'),
              onPressed: () {
                Navigator.of(context).pop();
                if (encuestaId != null) {
                  _abrirEncuesta(url, encuestaId);
                }
              },
            ),
          ],
        );
      },
    );
  }

  // Función para verificar si el usuario ya respondió (opcional)
  Future<bool> _verificarSiRespondio(String encuestaId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      final response = await http.get(
        Uri.parse('${GlobalConfig.apiHost}/historial-encuesta-google'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200) {
        final List<dynamic> historial = json.decode(response.body);
        return historial.any((item) => item['encuesta'] == encuestaId);
      }
      return false;
    } catch (e) {
      return false;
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
          title: const Text(
            'Encuestas Vigentes',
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
      drawer: const CustomDrawer(),
      floatingActionButton: _userRole == 'superAdmin'
          ? FloatingActionButton(
              onPressed: () {
                Navigator.pushNamed(context, '/crear-encuesta');
              },
              backgroundColor: Colors.deepPurple,
              child: const Icon(Icons.add, color: Colors.white),
            )
          : null,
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
            onRefresh: _fetchEncuestas,
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _encuestas.isEmpty
                    ? const Center(
                        child: Text(
                          "No hay encuestas vigentes",
                          style: TextStyle(fontSize: 16, color: Colors.grey),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _encuestas.length,
                        itemBuilder: (context, index) {
                          final encuesta = _encuestas[index];
                          final diasRestantes = _diasRestantes(encuesta['fechaFin']);
                          
                          return FutureBuilder<bool>(
                            future: _verificarSiRespondio(encuesta['id']),
                            builder: (context, snapshot) {
                              final bool yaRespondio = snapshot.data ?? false;
                              
                              return Card(
                                elevation: 4,
                                margin: const EdgeInsets.only(bottom: 12),
                                child: InkWell(
                                  onTap: () => _abrirEncuesta(encuesta['rutaEncuesta'], encuesta['id']),
                                  borderRadius: BorderRadius.circular(15),
                                  child: Padding(
                                    padding: const EdgeInsets.all(16.0),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            CircleAvatar(
                                              backgroundColor: yaRespondio 
                                                  ? Colors.green
                                                  : (diasRestantes <= 3 ? Colors.orange : Colors.deepPurple),
                                              child: Icon(
                                                yaRespondio ? Icons.check : Icons.poll,
                                                color: Colors.white,
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    encuesta['nombre'] ?? 'Sin nombre',
                                                    style: const TextStyle(
                                                      fontWeight: FontWeight.bold,
                                                      fontSize: 16,
                                                    ),
                                                  ),
                                                  if (yaRespondio)
                                                    Container(
                                                      margin: const EdgeInsets.only(top: 4),
                                                      padding: const EdgeInsets.symmetric(
                                                          horizontal: 8, vertical: 2),
                                                      decoration: BoxDecoration(
                                                        color: Colors.green,
                                                        borderRadius: BorderRadius.circular(4),
                                                      ),
                                                      child: const Text(
                                                        'YA RESPONDIDA',
                                                        style: TextStyle(
                                                          color: Colors.white,
                                                          fontSize: 10,
                                                          fontWeight: FontWeight.bold,
                                                        ),
                                                      ),
                                                    )
                                                  else if (diasRestantes <= 3)
                                                    Container(
                                                      margin: const EdgeInsets.only(top: 4),
                                                      padding: const EdgeInsets.symmetric(
                                                          horizontal: 8, vertical: 2),
                                                      decoration: BoxDecoration(
                                                        color: Colors.orange,
                                                        borderRadius: BorderRadius.circular(4),
                                                      ),
                                                      child: Text(
                                                        diasRestantes == 0
                                                            ? 'ÚLTIMO DÍA'
                                                            : 'QUEDAN $diasRestantes DÍAS',
                                                        style: const TextStyle(
                                                          color: Colors.white,
                                                          fontSize: 10,
                                                          fontWeight: FontWeight.bold,
                                                        ),
                                                      ),
                                                    ),
                                                ],
                                              ),
                                            ),
                                            if (_superAdmin())
                                              PopupMenuButton(
                                                icon: const Icon(Icons.more_vert),
                                                itemBuilder: (context) => [
                                                  const PopupMenuItem(
                                                    value: 'estadisticas',
                                                    child: Row(
                                                      children: [
                                                        Icon(Icons.analytics, color: Colors.blue),
                                                        SizedBox(width: 8),
                                                        Text('Ver Estadísticas'),
                                                      ],
                                                    ),
                                                  ),
                                                  const PopupMenuItem(
                                                    value: 'editar',
                                                    child: Row(
                                                      children: [
                                                        Icon(Icons.edit, color: Colors.orange),
                                                        SizedBox(width: 8),
                                                        Text('Editar'),
                                                      ],
                                                    ),
                                                  ),
                                                  const PopupMenuItem(
                                                    value: 'eliminar',
                                                    child: Row(
                                                      children: [
                                                        Icon(Icons.delete, color: Colors.red),
                                                        SizedBox(width: 8),
                                                        Text('Eliminar'),
                                                      ],
                                                    ),
                                                  ),
                                                ],
                                                onSelected: (value) {
                                                  if (value == 'estadisticas') {
                                                    Navigator.push(
                                                      context,
                                                      MaterialPageRoute(
                                                        builder: (context) => EstadisticasEncuestaScreen(
                                                          encuesta: encuesta,
                                                        ),
                                                      ),
                                                    );
                                                  } else if (value == 'editar') {
                                                    _editarEncuesta(encuesta);
                                                  } else if (value == 'eliminar') {
                                                    _mostrarDialogoEliminar(
                                                        encuesta['id'], encuesta['nombre']);
                                                  }
                                                },
                                              ),
                                          ],
                                        ),
                                        if (encuesta['descripcion'] != null &&
                                            encuesta['descripcion'].isNotEmpty)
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
                                                encuesta['descripcion'],
                                                style: const TextStyle(
                                                  fontSize: 14,
                                                  color: Colors.black87,
                                                  fontStyle: FontStyle.italic,
                                                ),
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
                                                "📅 Finaliza: ${_formatearFecha(encuesta['fechaFin'])}",
                                                style: const TextStyle(color: Colors.black),
                                              ),
                                              Text(
                                                yaRespondio 
                                                    ? "✅ Ya completada - Toca para ver de nuevo"
                                                    : "🔗 Toca para responder",
                                                style: TextStyle(
                                                  color: yaRespondio ? Colors.green[700] : Colors.blue[700],
                                                  fontWeight: FontWeight.w500,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        // Mostrar botones de acción para superAdmin
                                        if (_superAdmin())
                                          Padding(
                                            padding: const EdgeInsets.only(top: 8),
                                            child: Row(
                                              mainAxisAlignment: MainAxisAlignment.end,
                                              children: [
                                                TextButton.icon(
                                                  onPressed: () => Navigator.push(
                                                    context,
                                                    MaterialPageRoute(
                                                      builder: (context) => EstadisticasEncuestaScreen(
                                                        encuesta: encuesta,
                                                      ),
                                                    ),
                                                  ),
                                                  icon: const Icon(Icons.analytics, color: Colors.blue, size: 18),
                                                  label: const Text(
                                                    'Estadísticas',
                                                    style: TextStyle(color: Colors.blue),
                                                  ),
                                                ),
                                                TextButton.icon(
                                                  onPressed: () => _editarEncuesta(encuesta),
                                                  icon: const Icon(Icons.edit, color: Colors.orange, size: 18),
                                                  label: const Text(
                                                    'Editar',
                                                    style: TextStyle(color: Colors.orange),
                                                  ),
                                                ),
                                                TextButton.icon(
                                                  onPressed: () => _mostrarDialogoEliminar(
                                                      encuesta['id'], encuesta['nombre']),
                                                  icon: const Icon(Icons.delete, color: Colors.red, size: 18),
                                                  label: const Text(
                                                    'Eliminar',
                                                    style: TextStyle(color: Colors.red),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                )  );
                              },
                            );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
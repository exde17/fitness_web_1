// ignore_for_file: use_build_context_synchronously

import 'dart:convert';
import 'package:fitness/screens/caracterizacion.dart';
import 'package:fitness/utils/config.dart';
import 'package:flutter/material.dart';
import 'package:qr_code_scanner_plus/qr_code_scanner_plus.dart';

// import 'package:qr_code_scanner/qr_code_scanner.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;

class EscanearQRScreen extends StatefulWidget {
  const EscanearQRScreen({super.key});

  @override
  _EscanearQRScreenState createState() => _EscanearQRScreenState();
}

class _EscanearQRScreenState extends State<EscanearQRScreen> {
  List<Map<String, dynamic>> _eventos = [];
  String? _selectedEventoId;
  final GlobalKey qrKey = GlobalKey(debugLabel: 'QR');
  QRViewController? _controller;
  bool _isScanning = true; // Para controlar si estamos escaneando activamente

  @override
  void initState() {
    super.initState();
    _fetchEventos();
  }

  Future<void> _fetchEventos() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      final response = await http.get(
        Uri.parse('${GlobalConfig.apiHost}/actividades/dia'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        logger.i('Eventos cargados: ${response.body}');
        final List<Map<String, dynamic>> eventosRaw = List<Map<String, dynamic>>.from(json.decode(response.body));
        final List<Map<String, dynamic>> eventosFiltrados = _filtrarActividadesPorHorario(eventosRaw);
        setState(() {
          _eventos = eventosFiltrados;
        });
        // No need for SnackBar here as we'll show a persistent message in the UI
      } else {
        logger.e('Error al cargar eventos: ${response.body}');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Error al obtener eventos')),
        );
      }
    } catch (e) {
      logger.e('Error de conexión: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Error de conexión')),
      );
    }
  }

  /// Filtra actividades por horario y checkAsistencia
  /// Formatea la hora de formato 24h a formato 12h con AM/PM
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

  List<Map<String, dynamic>> _filtrarActividadesPorHorario(List<Map<String, dynamic>> actividades) {
    final ahora = DateTime.now();
    List<Map<String, dynamic>> actividadesFiltradas = [];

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
        }
      }
    }
    return actividadesFiltradas;
  }

  // void _onQRViewCreated(QRViewController controller) {
  //   _controller = controller;
  //   controller.scannedDataStream.listen((scanData) {
  //     // Solo procesar si estamos en modo de escaneo activo
  //     if (!_isScanning) return;

  //     if (_selectedEventoId == null) {
  //       ScaffoldMessenger.of(context).showSnackBar(
  //         const SnackBar(content: Text('Debes seleccionar un evento antes de escanear')),
  //       );
  //       return;
  //     }

  //     if (scanData.code == null || scanData.code!.isEmpty) {
  //       ScaffoldMessenger.of(context).showSnackBar(
  //         const SnackBar(content: Text('Código QR inválido')),
  //       );
  //       return;
  //     }

  //     // Aseguramos que el código tenga el formato correcto
  //     final String documento = scanData.code!.trim();

  //     // Desactivar el escaneo mientras procesamos este código
  //     setState(() {
  //       _isScanning = false;
  //     });

  //     _registrarAsistencia(documento);
  //     _controller?.pauseCamera(); // Pausar la cámara después del escaneo
  //   });
  // }

  ///////////////////////////////////////////////////////
  void _onQRViewCreated(QRViewController controller) {
  _controller = controller;
  controller.scannedDataStream.listen((scanData) {
    // Solo procesar si estamos en modo de escaneo activo
    if (!_isScanning) return;

    if (_selectedEventoId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Debes seleccionar un evento antes de escanear')),
      );
      return;
    }

    // Validación silenciosa - solo continuar si hay datos válidos
    if (scanData.code == null || scanData.code!.trim().isEmpty || scanData.code!.trim().length < 3) {
      return; // Continuar escaneando sin mostrar mensaje de error
    }

    final String documento = scanData.code!.trim();

    // Desactivar el escaneo mientras procesamos este código
    setState(() {
      _isScanning = false;
    });

    _registrarAsistencia(documento);
    _controller?.pauseCamera();
  });
}

/// Valida que un ID sea un UUID válido
// bool _isValidUUID(String id) {
//   final RegExp uuidRegex = RegExp(
//     r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
//   );
//   return uuidRegex.hasMatch(id);
// }


  Future<void> _registrarAsistencia(String documento) async {
    if (_selectedEventoId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecciona un evento primero')),
      );
      // Reactivar el escaneo
      setState(() {
        _isScanning = true;
      });
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    final Map<String, dynamic> payload = {
      "actividad": _selectedEventoId,
      "documento": documento
    };

    try {
      final response = await http.post(
        Uri.parse('${GlobalConfig.apiHost}/asistencia'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: json.encode(payload),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Asistencia registrada con éxito'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Error al registrar asistencia: ${response.body}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('⚠️ Error de conexión: $e'),
          backgroundColor: Colors.orange,
          duration: const Duration(seconds: 3),
        ),
      );
    }

    // IMPORTANTE: Siempre pausar el scanner después de procesar
    // NO reactivar automáticamente - el usuario decidirá cuándo continuar
    _controller?.pauseCamera();
    setState(() {
      _isScanning = false; // Mantener en false para mostrar el botón de reinicio
    });
  }


  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // appBar: AppBar(title: const Text('Escanear QR')),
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
      body: Column(
        children: [
          // Mensaje persistente si no hay actividades habilitadas
          if (_eventos.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              margin: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.orange.shade100,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.orange, width: 1),
              ),
              child: const Text(
                'No hay actividades habilitadas en este horario.\n'
                'Si necesitas registrar asistencia, comunícate con el administrador para que habilite la asistencia.',
                style: TextStyle(
                  color: Colors.deepOrange,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: _eventos.isEmpty 
              ? const Text(
                  'No hay actividades disponibles para seleccionar',
                  style: TextStyle(
                    fontStyle: FontStyle.italic,
                    color: Colors.grey,
                  ),
                  textAlign: TextAlign.center,
                )
              : DropdownButtonFormField<String>(
              decoration: const InputDecoration(
                labelText: 'Selecciona una actividad',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.event),
              ),
              value: _selectedEventoId,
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
                // Verificar que id no sea nulo
                final String? id = evento['id']?.toString();
                
                // Solo crear un DropdownMenuItem si el id no es nulo
                if (id != null) {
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
                    value: id,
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
                } else {
                  // Si el id es nulo, devolver un elemento vacío que no se mostrará
                  return DropdownMenuItem<String>(
                    value: 'dummy_value_${DateTime.now().millisecondsSinceEpoch}',
                    enabled: false,
                    child: Container(), // Widget vacío
                  );
                }
              }).toList()
              // Filtrar los elementos con id nulo
              .where((item) => item.enabled != false)
              .toList(),
              onChanged: (value) {
                setState(() {
                  _selectedEventoId = value;
                });
              },
            ),
          ),
          Expanded(
            child: Stack(
              alignment: Alignment.center,
              children: [
                QRView(
                  key: qrKey,
                  onQRViewCreated: _onQRViewCreated,
                ),
                
                // Overlay cuando no está escaneando
                if (!_isScanning)
                  Container(
                    color: Colors.black54,
                    child: const Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.pause_circle_filled,
                            color: Colors.white,
                            size: 64,
                          ),
                          SizedBox(height: 16),
                          Text(
                            'Scanner Pausado',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(height: 8),
                          Text(
                            'Usa el botón de abajo para continuar escaneando',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 14,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),
                
                // Indicador de que está listo para escanear
                if (_isScanning && _selectedEventoId != null)
                  Positioned(
                    top: 20,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.green,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.qr_code_scanner, color: Colors.white, size: 20),
                          SizedBox(width: 8),
                          Text(
                            'Listo para escanear',
                            style: TextStyle(
                              color: Colors.white,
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
          // Botón para reiniciar el escaneo si es necesario
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                // Mostrar información de la actividad seleccionada
                if (_selectedEventoId != null) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.green[50],
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.green[300]!),
                    ),
                    child: Column(
                      children: [
                        const Icon(Icons.check_circle, color: Colors.green, size: 24),
                        const SizedBox(height: 4),
                        Text(
                          'Actividad seleccionada:',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.green[700],
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          _eventos.firstWhere((e) => e['id'] == _selectedEventoId)['tipoActividad']['nombre'] ?? 'Sin nombre',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.green[800],
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                
                // Botón de control del scanner
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _selectedEventoId == null ? null : () {
                      if (_isScanning) {
                        // Pausar scanner
                        setState(() {
                          _isScanning = false;
                        });
                        _controller?.pauseCamera();
                      } else {
                        // Reanudar scanner
                        setState(() {
                          _isScanning = true;
                        });
                        _controller?.resumeCamera();
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _isScanning ? Colors.orange : const Color(0xFF010066),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    icon: Icon(
                      _isScanning ? Icons.pause_circle : Icons.play_circle,
                      size: 24,
                    ),
                    label: Text(
                      _isScanning ? 'Pausar Scanner' : 'Iniciar Scanner',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                
                const SizedBox(height: 8),
                
                // Botón para cambiar actividad
                if (_selectedEventoId != null)
                  SizedBox(
                    width: double.infinity,
                    child: TextButton.icon(
                      onPressed: () {
                        setState(() {
                          _selectedEventoId = null;
                          _isScanning = false;
                        });
                        _controller?.pauseCamera();
                      },
                      icon: const Icon(Icons.change_circle, size: 20),
                      label: const Text('Cambiar Actividad'),
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.grey[600],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

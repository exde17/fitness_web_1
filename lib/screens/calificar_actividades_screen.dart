import 'dart:convert';
import 'package:fitness/auth/auth_service.dart';
import 'package:fitness/utils/config.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class CalificarActividadesScreen extends StatefulWidget {
  const CalificarActividadesScreen({super.key});

  @override
  State<CalificarActividadesScreen> createState() =>
      _CalificarActividadesScreenState();
}

class _CalificarActividadesScreenState
    extends State<CalificarActividadesScreen> {
  List<Map<String, dynamic>> _actividades = [];
  bool _isLoading = true;
  bool _hasError = false;
  bool _enviandoCalificacion = false;
  String _errorMessage = '';
  String _successMessage = '';
  
  // ID de la actividad seleccionada
  int? _selectedActivityId;

  // Actividad seleccionada para calificar (solo una a la vez)
  Map<String, dynamic>? _actividadSeleccionada;

  // Calificación seleccionada (1-5 estrellas)
  int _calificacionSeleccionada = 0;
  
  // Controlador para el campo de comentarios
  final TextEditingController _comentarioController = TextEditingController();
  
  // ScrollController para manejar el desplazamiento cuando aparece el teclado
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _fetchActividadesSinCalificar();
  }
  
  @override
  void dispose() {
    _comentarioController.dispose();
    _scrollController.dispose(); // Liberar el controlador de scroll
    super.dispose();
  }

  Future<void> _fetchActividadesSinCalificar() async {
    setState(() {
      _isLoading = true;
      _hasError = false;
      _errorMessage = '';
      _successMessage = '';
      _selectedActivityId = null;
      _actividadSeleccionada = null;
      _comentarioController.clear();
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      final response = await http.get(
        Uri.parse('${GlobalConfig.apiHost}/asistencia/no-calificadas'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        logger.i('Actividades sin calificar obtenidas con éxito');
        final Map<String, dynamic> data = json.decode(response.body);

        setState(() {
          _actividades = List<Map<String, dynamic>>.from(data['asistencias']);
          _isLoading = false;

          // Log para depuración
          if (_actividades.isNotEmpty) {
            logger.d(
                'Estructura de la primera actividad: ${json.encode(_actividades.first)}');

            // Verificar la estructura para ayudar en la depuración
            final firstActivity = _actividades.first;
            if (firstActivity.containsKey('actividad')) {
              logger.d('La actividad tiene un campo "actividad" anidado');
              if (firstActivity['actividad'] is Map) {
                logger.d(
                    'Campos disponibles en actividad: ${(firstActivity['actividad'] as Map).keys.join(', ')}');
              }
            } else {
              logger.d(
                  'Campos disponibles en el nivel principal: ${firstActivity.keys.join(', ')}');
            }
          }

          // Si no hay actividades para calificar
          if (_actividades.isEmpty) {
            _successMessage =
                'No tienes actividades pendientes por calificar. ¡Gracias por tus valoraciones!';
          }
        });
      } else {
        logger
            .e('Error al obtener actividades sin calificar: ${response.body}');
        setState(() {
          _hasError = true;
          _isLoading = false;
          _errorMessage =
              'No se pudieron cargar las actividades. Intenta de nuevo.';
        });
      }
    } catch (e) {
      logger.e('Error de conexión: $e');
      setState(() {
        _hasError = true;
        _isLoading = false;
        _errorMessage =
            'Error de conexión. Verifica tu internet e intenta de nuevo.';
      });
    }
  }

  Future<void> _enviarCalificacion() async {
    if (_actividadSeleccionada == null || _calificacionSeleccionada == 0) {
      setState(() {
        _errorMessage = 'Debes seleccionar una actividad y una calificación';
      });
      return;
    }

    setState(() {
      _enviandoCalificacion = true;
      _errorMessage = '';
      _successMessage = '';
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');
      
      // Obtener el ID de la actividad de manera segura
      final actividadId = _actividadSeleccionada!['actividad']['id'] ?? '';
      logger.i('ID de la actividad: $actividadId');
      
      // Obtener el comentario (puede estar vacío)
      final comentario = _comentarioController.text.trim();

      // Enviar la calificación como string aunque sea un valor numérico
      final response = await http.post(
        Uri.parse('${GlobalConfig.apiHost}/calificacion'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: json.encode({
          // Convertir explícitamente a string como requiere el backend
          'calificacion': _calificacionSeleccionada.toString(),
          'actividad': actividadId,
          'comentario': comentario, // Agregar el comentario al payload
        }),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        logger.i('Calificación enviada con éxito');
        setState(() {
          _enviandoCalificacion = false;
          _successMessage = '¡Gracias por tu calificación!';
          _calificacionSeleccionada = 0;
          _actividadSeleccionada = null;
          _selectedActivityId = null;
          _comentarioController.clear();
        });

        // Actualizar la lista de actividades sin calificar
        _fetchActividadesSinCalificar();
      } else {
        logger.e('Error al enviar calificación: ${response.body}');
        setState(() {
          _enviandoCalificacion = false;
          _errorMessage =
              'No se pudo enviar la calificación. Intenta de nuevo.';
        });
      }
    } catch (e) {
      logger.e('Error de conexión: $e');
      setState(() {
        _enviandoCalificacion = false;
        _errorMessage =
            'Error de conexión. Verifica tu internet e intenta de nuevo.';
      });
    }
  }

// Método para desplazar la vista cuando se enfoca el campo de comentarios
void _scrollToCommentField() {
  // Esperar a que el teclado aparezca y luego desplazar
  Future.delayed(const Duration(milliseconds: 300), () {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  });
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
    // Permitimos que el teclado redimensione la pantalla
    resizeToAvoidBottomInset: true,
    body: GestureDetector(
      // Cerrar el teclado al tocar fuera de un campo de texto
      onTap: () => FocusScope.of(context).unfocus(),
      child: Stack(
        children: [
          // Fondo
          Positioned.fill(
            child: Image.asset(
              'assets/img/fondo8.jpg',
              fit: BoxFit.cover,
            ),
          ),

          // Capa con degradado
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withOpacity(0.7),
                    Colors.black.withOpacity(0.5),
                  ],
                ),
              ),
            ),
          ),

          // Contenido principal con ListView en lugar de Column
          SafeArea(
            child: ListView(
              controller: _scrollController, // Asignar el controlador de scroll
              padding: const EdgeInsets.all(16.0),
              children: [
                // Título y descripción
                Text(
                  '¡Tu opinión es importante!',
                  style: GoogleFonts.lato(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Califica las actividades a las que has asistido para ayudarnos a mejorar.',
                  style: GoogleFonts.lato(
                    fontSize: 16,
                    color: Colors.white70,
                  ),
                ),
                const SizedBox(height: 24),

                // Mensajes de error o éxito
                if (_errorMessage.isNotEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.red.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.red.shade300),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.error_outline, color: Colors.red),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _errorMessage,
                            style: const TextStyle(color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                  ),

                if (_successMessage.isNotEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.green.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.green.shade300),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.check_circle_outline, color: Colors.green),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _successMessage,
                            style: const TextStyle(color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                  ),

                if (_errorMessage.isNotEmpty || _successMessage.isNotEmpty)
                  const SizedBox(height: 16),

                // Contenido principal
                _isLoading
                    ? const SizedBox(
                        height: 300,
                        child: Center(child: CircularProgressIndicator()),
                      )
                    : _actividades.isEmpty
                        ? SizedBox(
                            height: 300,
                            child: Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(
                                    Icons.star,
                                    size: 64,
                                    color: Colors.amber,
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    'No tienes actividades pendientes por calificar',
                                    textAlign: TextAlign.center,
                                    style: GoogleFonts.lato(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    '¡Gracias por tus valoraciones!',
                                    textAlign: TextAlign.center,
                                    style: GoogleFonts.lato(
                                      fontSize: 16,
                                      color: Colors.white70,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // Título de la sección
                              Text(
                                'Selecciona una actividad para calificar:',
                                style: GoogleFonts.lato(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 12),

                              // Lista de actividades - Usamos ListView.builder dentro de un Container con altura fija
                              Container(
                                height: 250,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(12),
                                  color: Colors.black.withOpacity(0.2),
                                ),
                                child: ListView.builder(
                                  padding: const EdgeInsets.all(8),
                                  itemCount: _actividades.length,
                                  itemBuilder: (context, index) {
                                    final actividad = _actividades[index];
                                    final actividadId = actividad['id'] as int?;
                                    final bool isSelected = _selectedActivityId == actividadId;

                                    // Extraer datos de forma segura
                                    final actividadData = actividad['actividad'] is Map
                                        ? actividad['actividad'] as Map<String, dynamic>
                                        : <String, dynamic>{};

                                    final tipoActividad = actividadData['tipoActividad'] is Map
                                        ? (actividadData['tipoActividad'] as Map)['nombre'] ?? 'Actividad'
                                        : 'Actividad';

                                    final fecha = actividadData['fecha'] != null
                                        ? _formatDate(actividadData['fecha'].toString())
                                        : 'Fecha no disponible';

                                    final hora = actividadData['hora'] ?? 'Hora no disponible';

                                    final parque = actividadData['parque'] is Map
                                        ? (actividadData['parque'] as Map)['nombre'] ?? 'Parque no especificado'
                                        : 'Parque no especificado';

                                    final instructor = actividadData['monitor'] is Map
                                        ? (actividadData['monitor'] as Map)['nombre'] ?? 'Instructor no especificado'
                                        : 'Instructor no especificado';

                                    return Card(
                                      elevation: 4,
                                      margin: const EdgeInsets.only(bottom: 12),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        side: isSelected
                                            ? BorderSide(color: Theme.of(context).primaryColor, width: 2)
                                            : BorderSide.none,
                                      ),
                                      child: InkWell(
                                        onTap: () {
                                          setState(() {
                                            if (_selectedActivityId == actividadId) {
                                              // Si ya está seleccionada, deseleccionar
                                              _selectedActivityId = null;
                                              _actividadSeleccionada = null;
                                            } else {
                                              // Seleccionar nueva actividad
                                              _selectedActivityId = actividadId;
                                              _actividadSeleccionada = actividad;
                                            }
                                            _calificacionSeleccionada = 0; // Resetear calificación
                                            _comentarioController.clear(); // Limpiar comentario
                                          });
                                        },
                                        borderRadius: BorderRadius.circular(12),
                                        child: Padding(
                                          padding: const EdgeInsets.all(16.0),
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                children: [
                                                  Icon(
                                                    Icons.fitness_center,
                                                    color: isSelected
                                                        ? Theme.of(context).primaryColor
                                                        : Colors.blueAccent,
                                                  ),
                                                  const SizedBox(width: 8),
                                                  Expanded(
                                                    child: Text(
                                                      tipoActividad,
                                                      style: TextStyle(
                                                        fontWeight: FontWeight.bold,
                                                        fontSize: 16,
                                                        color: isSelected
                                                            ? Theme.of(context).primaryColor
                                                            : null,
                                                      ),
                                                    ),
                                                  ),
                                                  if (isSelected)
                                                    const Icon(
                                                      Icons.check_circle,
                                                      color: Colors.green,
                                                    ),
                                                ],
                                              ),
                                              const SizedBox(height: 8),
                                              Row(
                                                children: [
                                                  const Icon(
                                                    Icons.calendar_today,
                                                    size: 16,
                                                    color: Colors.grey,
                                                  ),
                                                  const SizedBox(width: 4),
                                                  Expanded(
                                                    child: Text(
                                                      fecha,
                                                      overflow: TextOverflow.ellipsis,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 16),
                                                  const Icon(
                                                    Icons.access_time,
                                                    size: 16,
                                                    color: Colors.grey,
                                                  ),
                                                  const SizedBox(width: 4),
                                                  Text(hora),
                                                ],
                                              ),
                                              const SizedBox(height: 4),
                                              Row(
                                                children: [
                                                  const Icon(
                                                    Icons.location_on,
                                                    size: 16,
                                                    color: Colors.redAccent,
                                                  ),
                                                  const SizedBox(width: 4),
                                                  Expanded(
                                                    child: Text(
                                                      parque,
                                                      maxLines: 1,
                                                      overflow: TextOverflow.ellipsis,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(height: 4),
                                              Row(
                                                children: [
                                                  const Icon(
                                                    Icons.person,
                                                    size: 16,
                                                    color: Colors.orangeAccent,
                                                  ),
                                                  const SizedBox(width: 4),
                                                  Expanded(
                                                    child: Text(
                                                      'Instructor: $instructor',
                                                      maxLines: 1,
                                                      overflow: TextOverflow.ellipsis,
                                                      style: const TextStyle(
                                                        fontStyle: FontStyle.italic,
                                                      ),
                                                    ),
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

                              // Sección de calificación
                              if (_actividadSeleccionada != null) ...[
                                const SizedBox(height: 24),
                                Text(
                                  'Califica tu experiencia:',
                                  style: GoogleFonts.lato(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 12),

                                // Sistema de estrellas mejorado
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      vertical: 12, horizontal: 8),
                                  decoration: BoxDecoration(
                                    color: Colors.black26,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.center,
                                    children: List.generate(5, (index) {
                                      final starValue = index + 1;
                                      return GestureDetector(
                                        onTap: () {
                                          setState(() {
                                            _calificacionSeleccionada =
                                                starValue;
                                          });
                                        },
                                        child: Padding(
                                          padding:
                                              const EdgeInsets.symmetric(
                                                  horizontal: 8.0),
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                _calificacionSeleccionada >=
                                                        starValue
                                                    ? Icons.star
                                                    : Icons.star_border,
                                                color: Colors.amber,
                                                size: 40,
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                starValue.toString(),
                                                style: TextStyle(
                                                  color:
                                                      _calificacionSeleccionada >=
                                                              starValue
                                                          ? Colors.amber
                                                          : Colors.white70,
                                                  fontWeight:
                                                      _calificacionSeleccionada ==
                                                              starValue
                                                          ? FontWeight.bold
                                                          : FontWeight
                                                              .normal,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      );
                                    }),
                                  ),
                                ),

                                const SizedBox(height: 8),
                                Center(
                                  child: Text(
                                    _getCalificacionText(
                                        _calificacionSeleccionada),
                                    style: GoogleFonts.lato(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.amber,
                                    ),
                                  ),
                                ),

                                const SizedBox(height: 16),
                                
                                // Campo de comentarios con manejo de foco
                                Container(
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.9),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: TextField(
                                    controller: _comentarioController,
                                    maxLines: 3,
                                    decoration: InputDecoration(
                                      hintText: 'Escribe un comentario (opcional)',
                                      contentPadding: const EdgeInsets.all(16),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: BorderSide.none,
                                      ),
                                      filled: true,
                                      fillColor: Colors.transparent,
                                      prefixIcon: const Padding(
                                        padding: EdgeInsets.only(left: 16, bottom: 32),
                                        child: Icon(Icons.comment),
                                      ),
                                    ),
                                    // Cuando el campo recibe el foco, desplazar la vista
                                    onTap: _scrollToCommentField,
                                  ),
                                ),

                                const SizedBox(height: 24),

                                // Botón para enviar calificación
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton(
                                    onPressed:
                                        _calificacionSeleccionada > 0 &&
                                                !_enviandoCalificacion
                                            ? _enviarCalificacion
                                            : null,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor:
                                          const Color(0xFF010066),
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 16),
                                      shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(12),
                                      ),
                                    ),
                                    child: _enviandoCalificacion
                                        ? const SizedBox(
                                            height: 20,
                                            width: 20,
                                            child:
                                                CircularProgressIndicator(
                                              strokeWidth: 2,
                                              valueColor:
                                                  AlwaysStoppedAnimation<
                                                      Color>(Colors.white),
                                            ),
                                          )
                                        : const Text(
                                            'Enviar Calificación',
                                            style: TextStyle(fontSize: 16),
                                          ),
                                  ),
                                ),
                                
                                // Espacio adicional al final para evitar problemas con el teclado
                                const SizedBox(height: 100),
                              ],
                            ],
                          ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

  // @override
  // Widget build(BuildContext context) {
  //   return Scaffold(
  //     appBar: PreferredSize(
  //           preferredSize:
  //               const Size.fromHeight(37.0), // Adjust height as needed
  //           child: AppBar(
  //             elevation: 0, // Quitar sombra
  //             backgroundColor:
  //                 const Color(0xFF010066), // FF es la opacidad al 100%
  //             iconTheme: const IconThemeData(
  //                 color: Colors.white), // Aquí se cambia a blanco
  //             //icon
  //             actions: [
  //               Padding(
  //                 padding: const EdgeInsets.only(right: 16.0),
  //                 child: Image.asset(
  //                   'assets/img/modelo.jpg', // Ruta de la imagen en assets
  //                   height: 100, // Ajusta el tamaño de la imagen
  //                   width: 180,
  //                 ),
  //               ),
  //             ],
  //           ),
  //         ),
  //     // appBar: AppBar(
  //     //   title: Text(
  //     //     'Califica tus Actividades',
  //     //     style: GoogleFonts.lato(
  //     //       fontWeight: FontWeight.bold,
  //     //     ),
  //     //   ),
  //     //   backgroundColor: const Color(0xFF010066),
  //     //   elevation: 0,
  //     //   iconTheme: const IconThemeData(color: Colors.white),
  //     // ),
  //     body: Stack(
  //       children: [
  //         // Fondo
  //         Positioned.fill(
  //           child: Image.asset(
  //             'assets/img/fondo8.jpg',
  //             fit: BoxFit.cover,
  //           ),
  //         ),

  //         // Capa con degradado
  //         Positioned.fill(
  //           child: Container(
  //             decoration: BoxDecoration(
  //               gradient: LinearGradient(
  //                 begin: Alignment.topCenter,
  //                 end: Alignment.bottomCenter,
  //                 colors: [
  //                   Colors.black.withOpacity(0.7),
  //                   Colors.black.withOpacity(0.5),
  //                 ],
  //               ),
  //             ),
  //           ),
  //         ),

  //         // Contenido
  //         SafeArea(
  //           child: Padding(
  //             padding: const EdgeInsets.all(16.0),
  //             child: Column(
  //               crossAxisAlignment: CrossAxisAlignment.start,
  //               children: [
  //                 // Título y descripción
  //                 Text(
  //                   '¡Tu opinión es importante!',
  //                   style: GoogleFonts.lato(
  //                     fontSize: 24,
  //                     fontWeight: FontWeight.bold,
  //                     color: Colors.white,
  //                   ),
  //                 ),
  //                 const SizedBox(height: 8),
  //                 Text(
  //                   'Califica las actividades a las que has asistido para ayudarnos a mejorar.',
  //                   style: GoogleFonts.lato(
  //                     fontSize: 16,
  //                     color: Colors.white70,
  //                   ),
  //                 ),
  //                 const SizedBox(height: 24),

  //                 // Mensajes de error o éxito
  //                 if (_errorMessage.isNotEmpty)
  //                   Container(
  //                     width: double.infinity,
  //                     padding: const EdgeInsets.all(12),
  //                     decoration: BoxDecoration(
  //                       color: Colors.red.withOpacity(0.2),
  //                       borderRadius: BorderRadius.circular(8),
  //                       border: Border.all(color: Colors.red.shade300),
  //                     ),
  //                     child: Row(
  //                       children: [
  //                         const Icon(Icons.error_outline, color: Colors.red),
  //                         const SizedBox(width: 8),
  //                         Expanded(
  //                           child: Text(
  //                             _errorMessage,
  //                             style: const TextStyle(color: Colors.white),
  //                           ),
  //                         ),
  //                       ],
  //                     ),
  //                   ),

  //                 if (_successMessage.isNotEmpty)
  //                   Container(
  //                     width: double.infinity,
  //                     padding: const EdgeInsets.all(12),
  //                     decoration: BoxDecoration(
  //                       color: Colors.green.withOpacity(0.2),
  //                       borderRadius: BorderRadius.circular(8),
  //                       border: Border.all(color: Colors.green.shade300),
  //                     ),
  //                     child: Row(
  //                       children: [
  //                         const Icon(Icons.check_circle_outline,
  //                             color: Colors.green),
  //                         const SizedBox(width: 8),
  //                         Expanded(
  //                           child: Text(
  //                             _successMessage,
  //                             style: const TextStyle(color: Colors.white),
  //                           ),
  //                         ),
  //                       ],
  //                     ),
  //                   ),

  //                 if (_errorMessage.isNotEmpty || _successMessage.isNotEmpty)
  //                   const SizedBox(height: 16),

  //                 // Contenido principal
  //                 Expanded(
  //                   child: _isLoading
  //                       ? const Center(child: CircularProgressIndicator())
  //                       : _actividades.isEmpty
  //                           ? Center(
  //                               child: Column(
  //                                 mainAxisAlignment: MainAxisAlignment.center,
  //                                 children: [
  //                                   const Icon(
  //                                     Icons.star,
  //                                     size: 64,
  //                                     color: Colors.amber,
  //                                   ),
  //                                   const SizedBox(height: 16),
  //                                   Text(
  //                                     'No tienes actividades pendientes por calificar',
  //                                     textAlign: TextAlign.center,
  //                                     style: GoogleFonts.lato(
  //                                       fontSize: 18,
  //                                       fontWeight: FontWeight.bold,
  //                                       color: Colors.white,
  //                                     ),
  //                                   ),
  //                                   const SizedBox(height: 8),
  //                                   Text(
  //                                     '¡Gracias por tus valoraciones!',
  //                                     textAlign: TextAlign.center,
  //                                     style: GoogleFonts.lato(
  //                                       fontSize: 16,
  //                                       color: Colors.white70,
  //                                     ),
  //                                   ),
  //                                 ],
  //                               ),
  //                             )
  //                           : Column(
  //                               crossAxisAlignment: CrossAxisAlignment.start,
  //                               children: [
  //                                 // Título de la sección
  //                                 Text(
  //                                   'Selecciona una actividad para calificar:',
  //                                   style: GoogleFonts.lato(
  //                                     fontSize: 16,
  //                                     fontWeight: FontWeight.bold,
  //                                     color: Colors.white,
  //                                   ),
  //                                 ),
  //                                 const SizedBox(height: 12),

  //                                 // Lista de actividades
  //                                 Expanded(
  //                                   child: ListView.builder(
  //                                     itemCount: _actividades.length,
  //                                     itemBuilder: (context, index) {
  //                                       final actividad = _actividades[index];
  //                                       final actividadId = actividad['id'] as int?;
  //                                       final bool isSelected = _selectedActivityId == actividadId;

  //                                       // Extraer datos de forma segura
  //                                       final actividadData = actividad['actividad'] is Map
  //                                           ? actividad['actividad'] as Map<String, dynamic>
  //                                           : <String, dynamic>{};

  //                                       final tipoActividad = actividadData['tipoActividad'] is Map
  //                                           ? (actividadData['tipoActividad'] as Map)['nombre'] ?? 'Actividad'
  //                                           : 'Actividad';

  //                                       final fecha = actividadData['fecha'] != null
  //                                           ? _formatDate(actividadData['fecha'].toString())
  //                                           : 'Fecha no disponible';

  //                                       final hora = actividadData['hora'] ?? 'Hora no disponible';

  //                                       final parque = actividadData['parque'] is Map
  //                                           ? (actividadData['parque'] as Map)['nombre'] ?? 'Parque no especificado'
  //                                           : 'Parque no especificado';

  //                                       final instructor = actividadData['monitor'] is Map
  //                                           ? (actividadData['monitor'] as Map)['nombre'] ?? 'Instructor no especificado'
  //                                           : 'Instructor no especificado';

  //                                       return Card(
  //                                         elevation: 4,
  //                                         margin: const EdgeInsets.only(bottom: 12),
  //                                         shape: RoundedRectangleBorder(
  //                                           borderRadius: BorderRadius.circular(12),
  //                                           side: isSelected
  //                                               ? BorderSide(color: Theme.of(context).primaryColor, width: 2)
  //                                               : BorderSide.none,
  //                                         ),
  //                                         child: InkWell(
  //                                           onTap: () {
  //                                             setState(() {
  //                                               if (_selectedActivityId == actividadId) {
  //                                                 // Si ya está seleccionada, deseleccionar
  //                                                 _selectedActivityId = null;
  //                                                 _actividadSeleccionada = null;
  //                                               } else {
  //                                                 // Seleccionar nueva actividad
  //                                                 _selectedActivityId = actividadId;
  //                                                 _actividadSeleccionada = actividad;
  //                                               }
  //                                               _calificacionSeleccionada = 0; // Resetear calificación
  //                                               _comentarioController.clear(); // Limpiar comentario
  //                                             });
  //                                           },
  //                                           borderRadius: BorderRadius.circular(12),
  //                                           child: Padding(
  //                                             padding: const EdgeInsets.all(16.0),
  //                                             child: Column(
  //                                               crossAxisAlignment: CrossAxisAlignment.start,
  //                                               children: [
  //                                                 Row(
  //                                                   children: [
  //                                                     Icon(
  //                                                       Icons.fitness_center,
  //                                                       color: isSelected
  //                                                           ? Theme.of(context).primaryColor
  //                                                           : Colors.blueAccent,
  //                                                     ),
  //                                                     const SizedBox(width: 8),
  //                                                     Expanded(
  //                                                       child: Text(
  //                                                         tipoActividad,
  //                                                         style: TextStyle(
  //                                                           fontWeight: FontWeight.bold,
  //                                                           fontSize: 16,
  //                                                           color: isSelected
  //                                                               ? Theme.of(context).primaryColor
  //                                                               : null,
  //                                                         ),
  //                                                       ),
  //                                                     ),
  //                                                     if (isSelected)
  //                                                       const Icon(
  //                                                         Icons.check_circle,
  //                                                         color: Colors.green,
  //                                                       ),
  //                                                   ],
  //                                                 ),
  //                                                 const SizedBox(height: 8),
  //                                                 Row(
  //                                                   children: [
  //                                                     const Icon(
  //                                                       Icons.calendar_today,
  //                                                       size: 16,
  //                                                       color: Colors.grey,
  //                                                     ),
  //                                                     const SizedBox(width: 4),
  //                                                     Expanded(
  //                                                       child: Text(
  //                                                         fecha,
  //                                                         overflow: TextOverflow.ellipsis,
  //                                                       ),
  //                                                     ),
  //                                                     const SizedBox(width: 16),
  //                                                     const Icon(
  //                                                       Icons.access_time,
  //                                                       size: 16,
  //                                                       color: Colors.grey,
  //                                                     ),
  //                                                     const SizedBox(width: 4),
  //                                                     Text(hora),
  //                                                   ],
  //                                                 ),
  //                                                 const SizedBox(height: 4),
  //                                                 Row(
  //                                                   children: [
  //                                                     const Icon(
  //                                                       Icons.location_on,
  //                                                       size: 16,
  //                                                       color: Colors.redAccent,
  //                                                     ),
  //                                                     const SizedBox(width: 4),
  //                                                     Expanded(
  //                                                       child: Text(
  //                                                         parque,
  //                                                         maxLines: 1,
  //                                                         overflow: TextOverflow.ellipsis,
  //                                                       ),
  //                                                     ),
  //                                                   ],
  //                                                 ),
  //                                                 const SizedBox(height: 4),
  //                                                 Row(
  //                                                   children: [
  //                                                     const Icon(
  //                                                       Icons.person,
  //                                                       size: 16,
  //                                                       color: Colors.orangeAccent,
  //                                                     ),
  //                                                     const SizedBox(width: 4),
  //                                                     Expanded(
  //                                                       child: Text(
  //                                                         'Instructor: $instructor',
  //                                                         maxLines: 1,
  //                                                         overflow: TextOverflow.ellipsis,
  //                                                         style: const TextStyle(
  //                                                           fontStyle: FontStyle.italic,
  //                                                         ),
  //                                                       ),
  //                                                     ),
  //                                                   ],
  //                                                 ),
  //                                               ],
  //                                             ),
  //                                           ),
  //                                         ),
  //                                       );
  //                                     },
  //                                   ),
  //                                 ),

  //                                 // Sección de calificación
  //                                 if (_actividadSeleccionada != null) ...[
  //                                   const SizedBox(height: 24),
  //                                   Text(
  //                                     'Califica tu experiencia:',
  //                                     style: GoogleFonts.lato(
  //                                       fontSize: 16,
  //                                       fontWeight: FontWeight.bold,
  //                                       color: Colors.white,
  //                                     ),
  //                                   ),
  //                                   const SizedBox(height: 12),

  //                                   // Sistema de estrellas mejorado
  //                                   Container(
  //                                     padding: const EdgeInsets.symmetric(
  //                                         vertical: 12, horizontal: 8),
  //                                     decoration: BoxDecoration(
  //                                       color: Colors.black26,
  //                                       borderRadius: BorderRadius.circular(12),
  //                                     ),
  //                                     child: Row(
  //                                       mainAxisAlignment:
  //                                           MainAxisAlignment.center,
  //                                       children: List.generate(5, (index) {
  //                                         final starValue = index + 1;
  //                                         return GestureDetector(
  //                                           onTap: () {
  //                                             setState(() {
  //                                               _calificacionSeleccionada =
  //                                                   starValue;
  //                                             });
  //                                           },
  //                                           child: Padding(
  //                                             padding:
  //                                                 const EdgeInsets.symmetric(
  //                                                     horizontal: 8.0),
  //                                             child: Column(
  //                                               mainAxisSize: MainAxisSize.min,
  //                                               children: [
  //                                                 Icon(
  //                                                   _calificacionSeleccionada >=
  //                                                           starValue
  //                                                       ? Icons.star
  //                                                       : Icons.star_border,
  //                                                   color: Colors.amber,
  //                                                   size: 40,
  //                                                 ),
  //                                                 const SizedBox(height: 4),
  //                                                 Text(
  //                                                   starValue.toString(),
  //                                                   style: TextStyle(
  //                                                     color:
  //                                                         _calificacionSeleccionada >=
  //                                                                 starValue
  //                                                             ? Colors.amber
  //                                                             : Colors.white70,
  //                                                     fontWeight:
  //                                                         _calificacionSeleccionada ==
  //                                                                 starValue
  //                                                             ? FontWeight.bold
  //                                                             : FontWeight
  //                                                                 .normal,
  //                                                   ),
  //                                                 ),
  //                                               ],
  //                                             ),
  //                                           ),
  //                                         );
  //                                       }),
  //                                     ),
  //                                   ),

  //                                   const SizedBox(height: 8),
  //                                   Center(
  //                                     child: Text(
  //                                       _getCalificacionText(
  //                                           _calificacionSeleccionada),
  //                                       style: GoogleFonts.lato(
  //                                         fontSize: 16,
  //                                         fontWeight: FontWeight.bold,
  //                                         color: Colors.amber,
  //                                       ),
  //                                     ),
  //                                   ),

  //                                   const SizedBox(height: 16),
                                    
  //                                   // Campo de comentarios
  //                                   Container(
  //                                     decoration: BoxDecoration(
  //                                       color: Colors.white.withOpacity(0.9),
  //                                       borderRadius: BorderRadius.circular(12),
  //                                     ),
  //                                     child: TextField(
  //                                       controller: _comentarioController,
  //                                       maxLines: 3,
  //                                       decoration: InputDecoration(
  //                                         hintText: 'Escribe un comentario (opcional)',
  //                                         contentPadding: const EdgeInsets.all(16),
  //                                         border: OutlineInputBorder(
  //                                           borderRadius: BorderRadius.circular(12),
  //                                           borderSide: BorderSide.none,
  //                                         ),
  //                                         filled: true,
  //                                         fillColor: Colors.transparent,
  //                                         prefixIcon: const Padding(
  //                                           padding: EdgeInsets.only(left: 16, bottom: 32),
  //                                           child: Icon(Icons.comment),
  //                                         ),
  //                                       ),
  //                                     ),
  //                                   ),

  //                                   const SizedBox(height: 24),

  //                                   // Botón para enviar calificación
  //                                   SizedBox(
  //                                     width: double.infinity,
  //                                     child: ElevatedButton(
  //                                       onPressed:
  //                                           _calificacionSeleccionada > 0 &&
  //                                                   !_enviandoCalificacion
  //                                               ? _enviarCalificacion
  //                                               : null,
  //                                       style: ElevatedButton.styleFrom(
  //                                         backgroundColor:
  //                                             const Color(0xFF010066),
  //                                         foregroundColor: Colors.white,
  //                                         padding: const EdgeInsets.symmetric(
  //                                             vertical: 16),
  //                                         shape: RoundedRectangleBorder(
  //                                           borderRadius:
  //                                               BorderRadius.circular(12),
  //                                         ),
  //                                       ),
  //                                       child: _enviandoCalificacion
  //                                           ? const SizedBox(
  //                                               height: 20,
  //                                               width: 20,
  //                                               child:
  //                                                   CircularProgressIndicator(
  //                                                 strokeWidth: 2,
  //                                                 valueColor:
  //                                                     AlwaysStoppedAnimation<
  //                                                         Color>(Colors.white),
  //                                               ),
  //                                             )
  //                                           : const Text(
  //                                               'Enviar Calificación',
  //                                               style: TextStyle(fontSize: 16),
  //                                             ),
  //                                     ),
  //                                   ),
  //                                 ],
  //                               ],
  //                             ),
  //                 ),
  //               ],
  //             ),
  //           ),
  //         ),
  //       ],
  //     ),
  //   );
  // }

  // Formatear fecha
  String _formatDate(String dateStr) {
    try {
      if (dateStr.isEmpty) {
        return 'Fecha no disponible';
      }
      
      // Intentar varios formatos de fecha
      DateTime? date;

      try {
        // Formato ISO
        date = DateTime.parse(dateStr);
      } catch (_) {
        try {
          // Formato con milisegundos (timestamp)
          if (dateStr.contains('.') || dateStr.length >= 10) {
            final timestamp = int.tryParse(dateStr.split('.').first);
            if (timestamp != null) {
              date = DateTime.fromMillisecondsSinceEpoch(timestamp);
            }
          }
        } catch (_) {}
      }

      if (date == null) {
        return 'Fecha inválida';
      }

      return '${date.day}/${date.month}/${date.year}';
    } catch (e) {
      logger.e('Error al formatear fecha: $e');
      return 'Fecha inválida';
    }
  }

  // Obtener texto descriptivo según la calificación
  String _getCalificacionText(int calificacion) {
    switch (calificacion) {
      case 1:
        return 'Muy insatisfecho';
      case 2:
        return 'Insatisfecho';
      case 3:
        return 'Neutral';
      case 4:
        return 'Satisfecho';
      case 5:
        return 'Muy satisfecho';
      default:
        return 'Selecciona una calificación';
    }
  }
}

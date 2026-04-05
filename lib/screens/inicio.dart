import 'dart:convert';
import 'package:fitness/auth/auth_service.dart';
import 'package:fitness/rutes.dart';
import 'package:fitness/utils/config.dart';
import 'package:fitness/utils/customDrawer.dart';
import 'package:fitness/utils/http_service.dart';
import 'package:fitness/widgets/eventos_horizontales_widget.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:focus_detector/focus_detector.dart';

class Inicio extends StatefulWidget {
  const Inicio({super.key});

  @override
  State<Inicio> createState() => _InicioState();
}

class _InicioState extends State<Inicio> with WidgetsBindingObserver {
  List<String> _roles = [];
  List<Map<String, dynamic>> _actividades = [];
  List<Map<String, dynamic>> _actividadesFiltradas = [];
  List<Map<String, dynamic>> _parques = [];
  bool _isLoading = true;
  bool _hasError = false;
  bool _isUser = false;
  bool _isMonitor = false;
  bool _isSuperAdmin = false;
  bool _isUserFlag = false;
  int _usuariosNoAprobadosCount = 0;
  String? _parqueSeleccionado; // null significa "Todos los parques"
  bool _isLoadingParques = false;
  bool _fechaExpedicionNull = false;

  String name = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadUserRole();
    _fetchParques();
    _fetchActividadesDelDia();
    _checkUserRole();
    _fetchUsuariosNoAprobadosCount();
    _verificarFechaExpedicion();
    // Verificar si el usuario ya está autenticado
    _checkAuthentication();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshData();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _loadUserRole() async {
    final prefs = await SharedPreferences.getInstance();
    final String? roleString = prefs.getString('role');

    if (roleString != null) {
      setState(() {
        _roles = List<String>.from(json.decode(roleString));
      });
    }
  }

  bool _isMonitor1() {
    return _roles.contains('monitor');
  }

  bool _superAdmin() {
    return _roles.contains('superAdmin');
  }

  bool _isUserRole() {
    return _roles.contains('user');
  }

  bool _isMedico() {
    return _roles.contains('medico');
  }

  Future<void> _fetchUsuariosNoAprobadosCount() async {
    if (!_isMedico()) return;

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      if (token == null || token.isEmpty) return;

      final response = await http.get(
        Uri.parse('${GlobalConfig.apiHost}/parq/noaprobados'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        setState(() {
          _usuariosNoAprobadosCount = data.length;
        });
      }
    } catch (e) {
      // Si hay error, no mostramos nada
      setState(() {
        _usuariosNoAprobadosCount = 0;
      });
    }
  }

  // Verificar si fecha_expedicion_documento es null
  Future<void> _verificarFechaExpedicion() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final fechaExpedicion = prefs.getString('fecha_expedicion_documento');
      
      setState(() {
        _fechaExpedicionNull = fechaExpedicion == null || fechaExpedicion.isEmpty;
      });
    } catch (e) {
      logger.e('Error al verificar fecha de expedición: $e');
    }
  }

  // Función para obtener la lista de parques
  Future<void> _fetchParques() async {
    setState(() {
      _isLoadingParques = true;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      if (token == null || token.isEmpty) {
        setState(() {
          _isLoadingParques = false;
        });
        return;
      }

      final httpService = HttpService();
      final response = await httpService.get(
        '/parque',
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200) {
        logger.i('Parques obtenidos: ${response.body}');
        final List<dynamic> data = json.decode(response.body);
        setState(() {
          _parques = List<Map<String, dynamic>>.from(data);
          _isLoadingParques = false;
        });
      } else {
        logger.e('Error al obtener parques: ${response.statusCode}');
        setState(() {
          _isLoadingParques = false;
        });
      }
    } catch (e) {
      logger.e('Error al obtener parques: $e');
      setState(() {
        _isLoadingParques = false;
      });
    }
  }

  // Función para filtrar actividades por parque
  void _filtrarActividades() {
    if (_parqueSeleccionado == null || _parqueSeleccionado == 'todos') {
      // Mostrar todas las actividades
      setState(() {
        _actividadesFiltradas = _actividades;
      });
    } else {
      // Filtrar por parque seleccionado
      setState(() {
        _actividadesFiltradas = _actividades.where((actividad) {
          final parqueData = actividad['parque'];
          if (parqueData is Map) {
            final parqueId = parqueData['id']?.toString();
            return parqueId == _parqueSeleccionado;
          }
          return false;
        }).toList();
      });
    }
  }

  Future<void> _checkAuthentication() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    if (token != null && token.isNotEmpty) {
      // Solo cargar actividades si hay un token
      _fetchActividadesDelDia();
    } else {
      // Redirigir al login o mostrar un mensaje
      Navigator.of(context).pushReplacementNamed(Rutes.login);
    }
  }

  Future<void> _checkUserRole() async {
    final prefs = await SharedPreferences.getInstance();
    final List<dynamic> roles = json.decode(prefs.getString('role') ?? '[]');

    setState(() {
      _isUser = roles.contains('user');
      _isMonitor = roles.contains('monitor');
      _isSuperAdmin = roles.contains('superAdmin');
    });
  }

  Future<void> _fetchActividadesDelDia() async {
    setState(() {
      _isLoading = true;
      _hasError = false;
    });

    try {
      // Obtener SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      // Verificar si existe un token válido
      if (token == null || token.isEmpty) {
        logger.i(
            'No hay token disponible. El usuario debe iniciar sesión primero.');
        setState(() {
          _isLoading = false;
          _actividades = []; // Establece una lista vacía
        });
        return; // Salir temprano sin mostrar error
      }

      name = prefs.getString('name') ?? 'sin nombre';

      // Usar HttpService en lugar de http directamente
      final httpService = HttpService();
      // Si hay token, continúa con la solicitud
      // final response = await httpService.get(
      //   Uri.parse('${GlobalConfig.apiHost}/actividades/dia'),
      //   headers: {'Authorization': 'Bearer $token'},
      // );
      final response = await httpService.get(
        '/actividades/dia',
        headers: {'Authorization': 'Bearer $token'},
      );

      // AQUÍ DEBES COLOCAR EL CÓDIGO PARA VERIFICAR EL ERROR 401
      if (response.statusCode == 401) {
        // Token expirado o inválido
        logger.w('Token expirado o inválido. Redirigiendo al login...');
        await prefs.clear(); // Limpiar datos de sesión

        // Redirigir al login
        Navigator.of(context).pushReplacementNamed(Rutes.login);
        return;
      }

      // Procesar respuesta exitosa (200 o 201)
      if (response.statusCode == 200 || response.statusCode == 201) {
        logger.i('Actividades del día obtenidas con éxito ${response.body}');
        final List<dynamic> data = json.decode(response.body);

        setState(() {
          _actividades = data.map((item) {
            Map<String, dynamic> actividad = Map<String, dynamic>.from(item);
            if (actividad['motivoCancelado'] == null) {
              actividad['motivoCancelado'] = '';
            }
            return actividad;
          }).toList();

          _isLoading = false;
        });

        // Aplicar filtro después de cargar
        _filtrarActividades();
      } else {
        // Cualquier otro error (no 401)
        logger.e('Error al obtener actividades: ${response.body}');
        setState(() {
          _hasError = true;
          _isLoading = false;
        });
      }
    } catch (e) {
      logger.e('Error al obtener actividades: $e');
      setState(() {
        _hasError = true;
        _isLoading = false;
      });
    }
  }

  Future<void> _refreshData() async {
    setState(() {
      _isLoading = true;
      _hasError = false;
    });

    await _fetchActividadesDelDia();
    await _fetchUsuariosNoAprobadosCount();

    setState(() {});
  }

  // Widget para el filtro de parques
  Widget _buildFiltroParques(double screenWidth) {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: screenWidth * 0.05),
      padding: EdgeInsets.all(screenWidth * 0.04),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.95),
        borderRadius: BorderRadius.circular(12),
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
          Row(
            children: [
              Icon(Icons.filter_list, color: Colors.deepPurple, size: screenWidth * 0.05),
              SizedBox(width: screenWidth * 0.02),
              Text(
                'Filtrar por parque:',
                style: TextStyle(
                  fontSize: screenWidth * 0.038,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
          SizedBox(height: screenWidth * 0.02),
          _isLoadingParques
              ? const Center(
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              : Container(
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey[300]!),
                  ),
                  padding: EdgeInsets.symmetric(horizontal: screenWidth * 0.03),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _parqueSeleccionado,
                      isExpanded: true,
                      icon: Icon(Icons.arrow_drop_down, color: Colors.deepPurple, size: screenWidth * 0.06),
                      style: TextStyle(
                        fontSize: screenWidth * 0.038,
                        color: Colors.black87,
                      ),
                      dropdownColor: Colors.white,
                      items: [
                        DropdownMenuItem<String>(
                          value: null,
                          child: Text(
                            'Todos los parques',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.deepPurple,
                              fontSize: screenWidth * 0.038,
                            ),
                          ),
                        ),
                        ..._parques.map((parque) {
                          return DropdownMenuItem<String>(
                            value: parque['id'].toString(),
                            child: Text(
                              parque['nombre'] ?? 'Sin nombre',
                              style: TextStyle(
                                fontSize: screenWidth * 0.038,
                              ),
                            ),
                          );
                        }).toList(),
                      ],
                      onChanged: (String? newValue) {
                        setState(() {
                          _parqueSeleccionado = newValue;
                          _filtrarActividades();
                        });
                      },
                    ),
                  ),
                ),
        ],
      ),
    );
  }

  // Método para mostrar diálogo de notificaciones
  void _mostrarDialogoNotificaciones() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          title: Row(
            children: [
              Icon(Icons.notifications_active, color: Colors.red[700], size: 28),
              const SizedBox(width: 10),
              const Text(
                'Usuarios Pendientes',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.red[50],
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.red[200]!),
                ),
                child: Row(
                  children: [
                    Icon(Icons.people, color: Colors.red[700], size: 40),
                    const SizedBox(width: 15),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$_usuariosNoAprobadosCount',
                          style: TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                            color: Colors.red[700],
                          ),
                        ),
                        const Text(
                          'Usuarios sin aprobar',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.black87,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 15),
              const Text(
                'Estos usuarios están esperando la aprobación de su PARQ para poder acceder a las actividades del sistema.',
                style: TextStyle(fontSize: 14, color: Colors.black87),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text('Cerrar', style: TextStyle(fontSize: 16)),
            ),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.of(context).pop();
                Navigator.of(context).pushNamed(Rutes.userListNoAprobados).then((_) {
                  _fetchUsuariosNoAprobadosCount();
                });
              },
              icon: const Icon(Icons.list),
              label: const Text('Ver Lista'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red[700],
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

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
  Widget build(BuildContext context) {
    // Obtener dimensiones de la pantalla para diseño responsive
    final Size screenSize = MediaQuery.of(context).size;
    final double screenWidth = screenSize.width;
    final double screenHeight = screenSize.height;

    // Ajustar tamaños basados en el tamaño de la pantalla
    final double buttonRadius = screenWidth * 0.07; // Ajustar radio de botones
    final double titleFontSize = screenWidth * 0.055; // Tamaño de título
    final double subtitleFontSize = screenWidth * 0.04; // Tamaño de subtítulo
    final double sectionTitleSize =
        screenWidth * 0.045; // Tamaño de título de sección

    return FocusDetector(
      onFocusGained: () {
        logger.i('Pantalla de inicio en foco, actualizando datos...');
        _refreshData();
      },
      child: Scaffold(
        appBar: PreferredSize(
          preferredSize: const Size.fromHeight(37.0),
          child: AppBar(
            elevation: 0,
            backgroundColor: const Color(0xFF010066),
            iconTheme: const IconThemeData(color: Colors.white),
            actions: [
              // Campana de notificaciones para médicos
              if (_isMedico())
                Padding(
                  padding: const EdgeInsets.only(right: 8.0),
                  child: Stack(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.notifications, color: Colors.white, size: 28),
                        onPressed: _usuariosNoAprobadosCount > 0 
                          ? _mostrarDialogoNotificaciones
                          : () {
                              Navigator.of(context).pushNamed(Rutes.userListNoAprobados).then((_) {
                                _fetchUsuariosNoAprobadosCount();
                              });
                            },
                      ),
                      if (_usuariosNoAprobadosCount > 0)
                        Positioned(
                          right: 8,
                          top: 8,
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: Colors.red,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            constraints: const BoxConstraints(
                              minWidth: 18,
                              minHeight: 18,
                            ),
                            child: Text(
                              _usuariosNoAprobadosCount > 99 ? '99+' : '$_usuariosNoAprobadosCount',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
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
        // Usamos un Stack como contenedor principal
        body: Stack(
          children: [
            // Fondo de pantalla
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
                      Colors.black.withOpacity(0.6),
                      Colors.black.withOpacity(0.2),
                    ],
                  ),
                ),
              ),
            ),

            // Contenido principal con RefreshIndicator para permitir pull-to-refresh
            SafeArea(
              child: RefreshIndicator(
                onRefresh: _refreshData,
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    // Encabezado con título y subtítulo
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: screenWidth * 0.05,
                          vertical: screenHeight * 0.02,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Título de bienvenida
                            Text(
                              "¡Bienvenido, $name!",
                              style: GoogleFonts.lato(
                                fontSize: titleFontSize,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            SizedBox(height: screenHeight * 0.01),
                            Text(
                              "Listo para tu próximo entrenamiento al aire libre?",
                              style: GoogleFonts.lato(
                                fontSize: subtitleFontSize,
                                color: Colors.white70,
                              ),
                            ),
                            SizedBox(height: screenHeight * 0.02),
                          ],
                        ),
                      ),
                    ),

                    // Banner de actualización de fecha de expedición (si es null)
                    if (_fechaExpedicionNull)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: screenWidth * 0.05,
                            vertical: screenHeight * 0.01,
                          ),
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.amber[100],
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: Colors.amber[700]!,
                                width: 2,
                              ),
                            ),
                            padding: EdgeInsets.all(screenWidth * 0.04),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      Icons.warning_amber_rounded,
                                      color: Colors.amber[900],
                                      size: screenWidth * 0.08,
                                    ),
                                    SizedBox(width: screenWidth * 0.03),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Actualizar datos',
                                            style: TextStyle(
                                              fontSize: screenWidth * 0.045,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.amber[900],
                                            ),
                                          ),
                                          SizedBox(height: screenWidth * 0.01),
                                          Text(
                                            'Necesitas agregar la fecha de expedición de tu documento para continuar.',
                                            style: TextStyle(
                                              fontSize: screenWidth * 0.035,
                                              color: Colors.amber[800],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                SizedBox(height: screenHeight * 0.015),
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton.icon(
                                    onPressed: () {
                                      Navigator.of(context)
                                          .pushNamed(Rutes.perfil)
                                          .then((_) {
                                        // Recargar la verificación después de volver
                                        _verificarFechaExpedicion();
                                      });
                                    },
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.amber[700],
                                      foregroundColor: Colors.white,
                                      padding: EdgeInsets.all(screenWidth * 0.03),
                                      shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(8),
                                      ),
                                    ),
                                    icon: Icon(
                                      Icons.edit,
                                      size: screenWidth * 0.05,
                                    ),
                                    label: Text(
                                      'Actualizar datos',
                                      style: TextStyle(
                                        fontSize: screenWidth * 0.04,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                            horizontal: screenWidth * 0.05),
                        child: Container(
                          width: double.infinity,
                          alignment: Alignment.center,
                          child: Wrap(
                            spacing: screenWidth * 0.05,
                            runSpacing: screenHeight * 0.02,
                            alignment: WrapAlignment.spaceEvenly,
                            children: [
                              _buildQRButton(context, buttonRadius),
                              if (_isMonitor1() || _superAdmin())
                                _buildCategoryButton(
                                  context,
                                  "Asistencia",
                                  Icons.flag,
                                  Colors.redAccent,
                                  '/asistencia-cedula',
                                  buttonRadius,
                                ),
                              if (_superAdmin())
                                _buildStadisticaButton(
                                  context,
                                  "Estadísticas",
                                  Icons.bar_chart,
                                  Colors.blueAccent,
                                  '/estadisticas-asistencia',
                                  buttonRadius,
                                ),
                              if (_isMonitor1())
                                _buildStadisticaButton(
                                  context,
                                  "Mis Actividades",
                                  Icons.calendar_today,
                                  Colors.greenAccent,
                                  '/monitor-activities-by-dates',
                                  buttonRadius,
                                ),
                              if (_isMonitor1())
                                _buildCategoryButton(
                                  context,
                                  "Mis Calificaciones",
                                  Icons.star_rate,
                                  Colors.deepOrangeAccent,
                                  '/calificaciones-monitor',
                                  buttonRadius,
                                ),
                              // Nuevo botón para listar actividades (superadmin)
                              if (_isUserRole())
                                _buildCategoryButton(
                                  context,
                                  "Actividades por Fecha",
                                  Icons.list_alt,
                                  Colors.amberAccent,
                                  '/list-activity-super',
                                  buttonRadius,
                                ),
                              // Botón para acceder a las actividades calificadas
                              if (_superAdmin())
                                _buildCategoryButton(
                                  context,
                                  "Calificaciones",
                                  Icons.star_rate,
                                  Colors.orangeAccent,
                                  '/actividades-calificadas',
                                  buttonRadius,
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    // Espacio entre secciones
                    SliverToBoxAdapter(
                      child: SizedBox(height: screenHeight * 0.02),
                    ),

                    // Widget de eventos horizontales
                    const SliverToBoxAdapter(
                      child: EventosHorizontalesWidget(),
                    ),

                    // Espacio entre secciones
                    SliverToBoxAdapter(
                      child: SizedBox(height: screenHeight * 0.02),
                    ),

                    // Título de actividades del día
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                            horizontal: screenWidth * 0.05),
                        child: Text(
                          "Actividades de la Semana",
                          style: GoogleFonts.lato(
                            fontSize: sectionTitleSize,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),

                    // Espacio entre título y filtro
                    SliverToBoxAdapter(
                      child: SizedBox(height: screenHeight * 0.015),
                    ),

                    // Filtro de parques
                    SliverToBoxAdapter(
                      child: _buildFiltroParques(screenWidth),
                    ),

                    // Espacio entre filtro y lista
                    SliverToBoxAdapter(
                      child: SizedBox(height: screenHeight * 0.015),
                    ),

                    // Lista de actividades
                    _isLoading
                        ? const SliverFillRemaining(
                            hasScrollBody: false,
                            child: Center(
                              child: CircularProgressIndicator(),
                            ),
                          )
                        : _hasError
                            ? const SliverFillRemaining(
                                hasScrollBody: false,
                                child: Center(
                                  child: Text(
                                    "Error al cargar actividades",
                                    style: TextStyle(color: Colors.white),
                                  ),
                                ),
                              )
                            : _actividades.isEmpty
                            ? SliverFillRemaining(
                                hasScrollBody: false,
                                child: Center(
                                  child: Text(
                                    _parqueSeleccionado != null
                                        ? "No hay actividades para el parque seleccionado."
                                        : "No hay actividades programadas para hoy.",
                                    style: const TextStyle(color: Colors.white),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              )
                            : SliverPadding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: screenWidth * 0.05,
                                      vertical: screenHeight * 0.01,
                                    ),
                                    sliver: SliverList(
                                      delegate: SliverChildBuilderDelegate(
                                        (context, index) {
                                          return _buildActividadCard(
                                              _actividadesFiltradas[index]);
                                        },
                                        childCount: _actividadesFiltradas.length,
                                      ),
                                    ),
                                  ),                    // Espacio adicional al final para evitar que el contenido quede oculto por la barra de navegación
                    SliverToBoxAdapter(
                      child: SizedBox(height: screenHeight * 0.02),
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

  // @override
  // Widget build(BuildContext context) {
  //   // Obtener dimensiones de la pantalla para diseño responsive
  //   final Size screenSize = MediaQuery.of(context).size;
  //   final double screenWidth = screenSize.width;
  //   final double screenHeight = screenSize.height;

  //   // Ajustar tamaños basados en el tamaño de la pantalla
  //   final double buttonRadius = screenWidth * 0.07; // Ajustar radio de botones
  //   final double titleFontSize = screenWidth * 0.055; // Tamaño de título
  //   final double subtitleFontSize = screenWidth * 0.04; // Tamaño de subtítulo
  //   final double sectionTitleSize = screenWidth * 0.045; // Tamaño de título de sección

  //   return FocusDetector(
  //     onFocusGained: () {
  //       logger.i('Pantalla de inicio en foco, actualizando datos...');
  //       _refreshData();
  //     },
  //     child: Scaffold(
  //       appBar: PreferredSize(
  //         preferredSize: const Size.fromHeight(37.0),
  //         child: AppBar(
  //           elevation: 0,
  //           backgroundColor: const Color(0xFF010066),
  //           iconTheme: const IconThemeData(color: Colors.white),
  //           actions: [
  //             Padding(
  //               padding: const EdgeInsets.only(right: 16.0),
  //               child: Image.asset(
  //                 'assets/img/modelo.jpg',
  //                 height: 100,
  //                 width: 180,
  //               ),
  //             ),
  //           ],
  //         ),
  //       ),
  //       drawer: const CustomDrawer(),
  //       body: RefreshIndicator(
  //         onRefresh: _refreshData,
  //         child: LayoutBuilder(
  //           builder: (context, constraints) {
  //             return Stack(
  //               children: [
  //                 // Fondo de pantalla
  //                 Positioned.fill(
  //                   child: Image.asset(
  //                     'assets/img/fondo8.jpg',
  //                     fit: BoxFit.cover,
  //                   ),
  //                 ),

  //                 // Capa con degradado
  //                 Positioned.fill(
  //                   child: Container(
  //                     decoration: BoxDecoration(
  //                       gradient: LinearGradient(
  //                         begin: Alignment.topCenter,
  //                         end: Alignment.bottomCenter,
  //                         colors: [
  //                           Colors.black.withOpacity(0.6),
  //                           Colors.black.withOpacity(0.2),
  //                         ],
  //                       ),
  //                     ),
  //                   ),
  //                 ),

  //                 // Contenido principal con SingleChildScrollView para permitir desplazamiento
  //                 SafeArea(
  //                   child: SingleChildScrollView(
  //                     physics: const AlwaysScrollableScrollPhysics(),
  //                     child: Padding(
  //                       padding: EdgeInsets.symmetric(
  //                         horizontal: screenWidth * 0.05, // 5% del ancho
  //                         vertical: screenHeight * 0.02, // 2% de la altura
  //                       ),
  //                       child: Column(
  //                         crossAxisAlignment: CrossAxisAlignment.start,
  //                         children: [
  //                           // Título de bienvenida
  //                           Text(
  //                             "¡Bienvenido, $name!",
  //                             style: GoogleFonts.lato(
  //                               fontSize: titleFontSize,
  //                               fontWeight: FontWeight.bold,
  //                               color: Colors.white,
  //                             ),
  //                           ),
  //                           SizedBox(height: screenHeight * 0.01),
  //                           Text(
  //                             "Listo para tu próximo entrenamiento al aire libre?",
  //                             style: GoogleFonts.lato(
  //                               fontSize: subtitleFontSize,
  //                               color: Colors.white70,
  //                             ),
  //                           ),
  //                           SizedBox(height: screenHeight * 0.02),

  //                           // Menú de botones - Adaptado para diferentes tamaños
  //                           Container(
  //                             width: double.infinity,
  //                             alignment: Alignment.center,
  //                             child: Wrap(
  //                               spacing: screenWidth * 0.05, // Espacio horizontal entre botones
  //                               runSpacing: screenHeight * 0.02, // Espacio vertical entre filas
  //                               alignment: WrapAlignment.spaceEvenly,
  //                               children: [
  //                                 _buildQRButton(context, buttonRadius),
  //                                 if (_isMonitor1() || _superAdmin())
  //                                   _buildCategoryButton(
  //                                     context,
  //                                     "Asistencia",
  //                                     Icons.flag,
  //                                     Colors.redAccent,
  //                                     '/asistencia-cedula',
  //                                     buttonRadius,
  //                                   ),
  //                                 if (_superAdmin())
  //                                   _buildStadisticaButton(
  //                                     context,
  //                                     "Estadísticas",
  //                                     Icons.bar_chart,
  //                                     Colors.blueAccent,
  //                                     '/estadisticas-caracterizacion',
  //                                     buttonRadius,
  //                                   ),
  //                                 if (_isMonitor1())
  //                                   _buildStadisticaButton(
  //                                     context,
  //                                     "Mis Actividades",
  //                                     Icons.calendar_today,
  //                                     Colors.greenAccent,
  //                                     '/monitor-activities-by-dates',
  //                                     buttonRadius,
  //                                   ),
  //                               ],
  //                             ),
  //                           ),
  //                           SizedBox(height: screenHeight * 0.02),

  //                           // Widget de eventos horizontales
  //                           const EventosHorizontalesWidget(),

  //                           SizedBox(height: screenHeight * 0.02),

  //                           // Título de actividades del día
  //                           Text(
  //                             "Actividades del Día",
  //                             style: GoogleFonts.lato(
  //                               fontSize: sectionTitleSize,
  //                               fontWeight: FontWeight.bold,
  //                               color: Colors.white,
  //                             ),
  //                           ),
  //                           SizedBox(height: screenHeight * 0.01),

  //                           // Lista de actividades
  //                           _isLoading
  //                               ? Container(
  //                                   height: screenHeight * 0.2,
  //                                   alignment: Alignment.center,
  //                                   child: const CircularProgressIndicator(),
  //                                 )
  //                               : _hasError
  //                                   ? Container(
  //                                       height: screenHeight * 0.2,
  //                                       alignment: Alignment.center,
  //                                       child: const Text(
  //                                         "Error al cargar actividades",
  //                                         style: TextStyle(color: Colors.white),
  //                                       ),
  //                                     )
  //                                   : _actividades.isEmpty
  //                                       ? Container(
  //                                           height: screenHeight * 0.2,
  //                                           alignment: Alignment.center,
  //                                           child: const Text(
  //                                             "No hay actividades programadas para hoy.",
  //                                             style: TextStyle(color: Colors.white),
  //                                           ),
  //                                         )
  //                                       : ListView.builder(
  //                                           shrinkWrap: true,
  //                                           physics: const NeverScrollableScrollPhysics(),
  //                                           itemCount: _actividades.length,
  //                                           itemBuilder: (context, index) {
  //                                             return _buildActividadCard(_actividades[index]);
  //                                           },
  //                                         ),

  //                           // Espacio adicional al final para evitar que el contenido quede oculto
  //                           SizedBox(height: screenHeight * 0.05),
  //                         ],
  //                       ),
  //                     ),
  //                   ),
  //                 ),
  //               ],
  //             );
  //           },
  //         ),
  //       ),
  //     ),
  //   );
  // }

  // Método para construir la tarjeta de actividad
  Widget _buildActividadCard(Map<String, dynamic> actividad) {
    // Obtener dimensiones de la pantalla para diseño responsive
    final Size screenSize = MediaQuery.of(context).size;
    final double screenWidth = screenSize.width;

    // Asegurarse de que los datos del usuario y parque existan
    final userData = actividad['user'] ?? {};
    final datosGenerales = userData['datosGenerales'] ?? [];
    final parqueData = actividad['parque'] ?? {};

    // Obtener el nombre del monitor de forma segura
    String monitorName = 'Sin nombre';
    if (datosGenerales is List && datosGenerales.isNotEmpty) {
      monitorName = datosGenerales[0]['name'] ?? 'Sin nombre';
    }

    // Obtener el nombre del parque de forma segura
    String parqueName = parqueData['nombre'] ?? 'Sin nombre';

    // Verificar si la actividad está cancelada
    bool isCancelled = actividad['estado'] == false;
    String motivoCancelado = actividad['motivoCancelado'] ?? '';

    // Obtener el nombre del tipo de actividad de forma segura
    String nombreActividad = 'Sin nombre';
    try {
      // Verificar si tipoActividad es un objeto
      if (actividad['tipoActividad'] is Map) {
        nombreActividad = actividad['tipoActividad']['nombre'] ?? 'Sin nombre';
      } else {
        // Si no es un objeto, usar el valor directamente
        nombreActividad =
            actividad['tipoActividad']?.toString() ?? 'Sin nombre';
      }
    } catch (e) {
      logger.e('Error al obtener nombre de actividad: $e');
      nombreActividad = 'Sin nombre';
    }

    // Obtener la descripción de la actividad
    String descripcion = actividad['descripcion'] ?? 'Sin descripción';

    // Formatear la fecha
    String fechaFormateada = 'Fecha no disponible';
    if (actividad['fecha'] != null) {
      try {
        final fecha = DateTime.parse(actividad['fecha']);
        fechaFormateada = '${fecha.day}/${fecha.month}/${fecha.year}';
      } catch (e) {
        logger.e('Error al formatear fecha: $e');
        fechaFormateada = actividad['fecha'];
      }
    }

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      margin: EdgeInsets.only(bottom: screenWidth * 0.03),
      // Cambiar el color de fondo si está cancelada
      color: isCancelled ? Colors.red.shade50 : null,
      child: Padding(
        padding: EdgeInsets.all(screenWidth * 0.03),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  isCancelled ? Icons.cancel : Icons.event,
                  color: isCancelled ? Colors.red : Colors.blueAccent,
                  size: screenWidth * 0.05,
                ),
                SizedBox(width: screenWidth * 0.02),
                Expanded(
                  child: Text(
                    nombreActividad,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: screenWidth * 0.04,
                      color: isCancelled ? Colors.red : null,
                      decoration:
                          isCancelled ? TextDecoration.lineThrough : null,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (isCancelled)
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: screenWidth * 0.02,
                      vertical: screenWidth * 0.01,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      "CANCELADA",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: screenWidth * 0.03,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
            SizedBox(height: screenWidth * 0.02),

            // Descripción de la actividad
            if (descripcion.isNotEmpty && descripcion != 'Sin descripción')
              Padding(
                padding: EdgeInsets.only(bottom: screenWidth * 0.02),
                child: Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(screenWidth * 0.02),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Descripción:",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: screenWidth * 0.035,
                        ),
                      ),
                      SizedBox(height: screenWidth * 0.01),
                      Text(
                        descripcion,
                        style: TextStyle(
                          fontSize: screenWidth * 0.035,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            // Información de fecha y hora
            _buildInfoRow(Icons.calendar_today, "📅 Fecha: $fechaFormateada",
                Colors.blue),
            _buildInfoRow(
                Icons.access_time,
                "🕒 Hora: ${_formatearHoraAmPm(actividad['hora'] ?? 'Hora no disponible')}",
                Colors.grey),
            _buildInfoRow(
                Icons.location_on, "📍 Parque: $parqueName", Colors.redAccent),
            _buildInfoRow(
                Icons.person, "🧑 Monitor: $monitorName", Colors.orangeAccent),

            // Mostrar el motivo de cancelación si la actividad está cancelada
            if (isCancelled && motivoCancelado.isNotEmpty)
              Padding(
                padding: EdgeInsets.only(top: screenWidth * 0.02),
                child: Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(screenWidth * 0.02),
                  decoration: BoxDecoration(
                    color: Colors.red.shade100,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.red.shade300),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Motivo de cancelación:",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.red,
                          fontSize: screenWidth * 0.035,
                        ),
                      ),
                      SizedBox(height: screenWidth * 0.01),
                      Text(
                        motivoCancelado,
                        style: TextStyle(
                          color: Colors.red,
                          fontSize: screenWidth * 0.035,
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

  // Método para construir filas de información
  Widget _buildInfoRow(IconData icon, String text, Color iconColor) {
    final double screenWidth = MediaQuery.of(context).size.width;

    return Padding(
      padding: EdgeInsets.only(bottom: screenWidth * 0.01),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            color: iconColor,
            size: screenWidth * 0.045,
          ),
          SizedBox(width: screenWidth * 0.02),
          Expanded(
            child: Text(
              text,
              style: TextStyle(fontSize: screenWidth * 0.035),
              overflow: TextOverflow.ellipsis,
              maxLines: 2,
            ),
          ),
        ],
      ),
    );
  }

  // Botón QR dinámico según el rol del usuario
  Widget _buildQRButton(BuildContext context, double radius) {
    return GestureDetector(
      onTap: () {
        String route = _isUser ? '/mi-qr' : '/leer-qr';
        Navigator.pushNamed(context, route);
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: radius,
            backgroundColor: Colors.purple.withOpacity(0.2),
            child: Icon(
              _isUser ? Icons.qr_code : Icons.qr_code_scanner,
              color: Colors.purple,
              size: radius * 0.9,
            ),
          ),
          SizedBox(height: radius * 0.2),
          Text(
            _isUser ? "Mi QR" : "Escanear",
            style: TextStyle(
              color: Colors.white,
              fontSize: radius * 0.5,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  // Botón de categoría
  Widget _buildCategoryButton(BuildContext context, String title, IconData icon,
      Color color, String route, double radius) {
    return GestureDetector(
      onTap: () {
        Navigator.pushNamed(context, route);
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: radius,
            backgroundColor: color.withOpacity(0.2),
            child: Icon(icon, color: color, size: radius * 0.9),
          ),
          SizedBox(height: radius * 0.2),
          Text(
            title,
            style: TextStyle(
              color: Colors.white,
              fontSize: radius * 0.5,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  // Botón de estadística
  Widget _buildStadisticaButton(BuildContext context, String title,
      IconData icon, Color color, String route, double radius) {
    return GestureDetector(
      onTap: () {
        Navigator.pushNamed(context, route);
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: radius,
            backgroundColor: color.withOpacity(0.2),
            child: Icon(icon, color: color, size: radius * 0.9),
          ),
          SizedBox(height: radius * 0.2),
          Text(
            title,
            style: TextStyle(
              color: Colors.white,
              fontSize: radius * 0.5,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

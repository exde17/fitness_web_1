import 'dart:async';
import 'dart:convert';
import 'package:fitness/auth/auth_service.dart';
import 'package:fitness/utils/config.dart';
import 'package:fitness/utils/customDrawer.dart';
import 'package:fitness/rutes.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'package:fitness/utils/http_service.dart';

class ProfileUpdateScreen extends StatefulWidget {
  const ProfileUpdateScreen({super.key});

  @override
  State<ProfileUpdateScreen> createState() => _ProfileUpdateScreenState();
}

class _ProfileUpdateScreenState extends State<ProfileUpdateScreen> {
  // Agregar esta línea con las otras declaraciones de variables
  List<String> _epsList = [];

  final _formKey = GlobalKey<FormState>();
  bool _isLoading = true;
  bool _isSaving = false;
  String? _userId;
  String? _errorMessage;

  // Form controllers
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _documentTypeController = TextEditingController();
  final TextEditingController _documentNumberController =
      TextEditingController();
  final TextEditingController _phoneNumberController = TextEditingController();
  final TextEditingController _birthDateController = TextEditingController();
  final TextEditingController _fechaExpedicionDocumentoController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _barrioController = TextEditingController();
  // final TextEditingController _comunaCorregimientoController = TextEditingController();
  final TextEditingController _etniaController = TextEditingController();
  final TextEditingController _discapacidadController = TextEditingController();
  final TextEditingController _genderController = TextEditingController();
  final TextEditingController _poblacionVulnerableController =
      TextEditingController();
  final TextEditingController _nivelEducativoController =
      TextEditingController();
  final TextEditingController _ocupacionController = TextEditingController();
  final TextEditingController _regimenSaludController = TextEditingController();
  final TextEditingController _epsController = TextEditingController();
  final TextEditingController _grupoSanquineoController =
      TextEditingController();
  final TextEditingController _contactoEmergenciaController =
      TextEditingController();
  final TextEditingController _telefonoContactoController =
      TextEditingController();
  // final TextEditingController _zonaController = TextEditingController();
  // Variables para el autocompletado de barrios
  List<String> _barrioSuggestions = [];
  bool _isLoadingBarrios = false;
  Timer? _debounce;
  bool _showBarrioSuggestions = false;
  String? _selectedBarrioId; // Variable to store the selected barrio ID

  // Focus nodes
  final FocusNode _barrioFocusNode = FocusNode();
  final FocusNode _comunaFocusNode = FocusNode();
  final FocusNode _etniaFocusNode = FocusNode();
  final FocusNode _discapacidadFocusNode = FocusNode();
  final FocusNode _poblacionVulnerableFocusNode = FocusNode();
  final FocusNode _epsFocusNode = FocusNode();
  final FocusNode _ocupacionFocusNode = FocusNode();
  final _neighborhoodController = TextEditingController();

  // Dropdown options
  final List<String> _documentTypes = [
    'Cedula de Ciudadania',
    'Pasaporte',
    'Tarjeta de Identidad',
    'DRIVER_LICENSE'
  ];
  final List<String> _genderOptions = [
    'Prefiero no responder',
    'No binario',
    'Hombre',
    'Mujer',
    'Hombre trans',
    'Mujer trans'
  ];
  final List<String> _bloodTypes = [
    'A+',
    'A-',
    'B+',
    'B-',
    'AB+',
    'AB-',
    'O+',
    'O-'
  ];
  final List<String> _regimenOptions = [
    'Contributivo',
    'Subsidiado',
    'Especial',
    'No afiliado'
  ];
  final List<String> _educationLevels = [
    'Primaria',
    'Secundaria',
    'Técnico',
    'Tecnólogo',
    'Profesional',
    'Postgrado',
    'Ninguno'
  ];
  final List<String> _zonaOption = ['urbana', 'rural'];

  // Listas para selects filtrados
  List<Map<String, dynamic>> _barrios = [];
  List<Map<String, dynamic>> _filteredBarrios = [];
  List<Map<String, dynamic>> _comunas = [];
  List<Map<String, dynamic>> _filteredComunas = [];
  List<Map<String, dynamic>> _etnias = [];
  List<Map<String, dynamic>> _filteredEtnias = [];
  List<Map<String, dynamic>> _discapacidades = [];
  List<Map<String, dynamic>> _filteredDiscapacidades = [];
  List<Map<String, dynamic>> _poblacionesVulnerables = [];
  List<Map<String, dynamic>> _filteredPoblacionesVulnerables = [];
  List<Map<String, dynamic>> _eps = [];
  List<Map<String, dynamic>> _filteredEps = [];
  List<Map<String, dynamic>> _ocupaciones = [];
  List<Map<String, dynamic>> _filteredOcupaciones = [];

  @override
  void initState() {
    super.initState();
    _fetchUserProfile();
    _fetchBarrios();
    // _fetchComunas();
    _fetchEtnias();
    _fetchDiscapacidades();
    _fetchPoblacionesVulnerables();
    _fetchEps();
    _fetchOcupaciones();
  }

  // Validaciones básicas
  String? _validateRequired(String? value) {
    if (value == null || value.isEmpty) {
      return 'Campo requerido';
    }
    return null;
  }

  @override
  void dispose() {
    // Dispose all controllers and focus nodes
    _nameController.dispose();
    _documentTypeController.dispose();
    _documentNumberController.dispose();
    _phoneNumberController.dispose();
    _birthDateController.dispose();
    _addressController.dispose();
    _barrioController.dispose();
    _neighborhoodController.dispose();
    // _comunaCorregimientoController.dispose();
    _etniaController.dispose();
    _discapacidadController.dispose();
    _genderController.dispose();
    _poblacionVulnerableController.dispose();
    _nivelEducativoController.dispose();
    _ocupacionController.dispose();
    _regimenSaludController.dispose();
    _epsController.dispose();
    _grupoSanquineoController.dispose();
    _contactoEmergenciaController.dispose();
    _telefonoContactoController.dispose();
    // _zonaController.dispose();
    _barrioFocusNode.dispose();
    _comunaFocusNode.dispose();
    _etniaFocusNode.dispose();
    _discapacidadFocusNode.dispose();
    _poblacionVulnerableFocusNode.dispose();
    _epsFocusNode.dispose();
    _ocupacionFocusNode.dispose();
    super.dispose();
  }

  // Métodos para obtener datos de selects filtrados
  Future<void> _fetchBarrios() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      if (token == null) {
        logger.e('No token found for fetching barrios');
        return;
      }

      final response = await http.get(
        Uri.parse('${GlobalConfig.apiHost}/barrio'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        setState(() {
          _barrios = List<Map<String, dynamic>>.from(data);
          _filteredBarrios = _barrios;
        });
        logger.i('Barrios cargados: ${_barrios.length}');
        logger.i('Lista de barrios: $_barrios');
      } else {
        logger.e('Error fetching barrios: ${response.statusCode}');
      }
    } catch (e) {
      logger.e('Exception fetching barrios: $e');
    }
  }

  Future<void> _searchBarrios(String query) async {
    if (query.isEmpty) {
      setState(() {
        _barrioSuggestions = [];
        _isLoadingBarrios = false;
        _showBarrioSuggestions = false;
      });
      return;
    }

    setState(() {
      _isLoadingBarrios = true;
      _showBarrioSuggestions = true;
    });

    try {
      final response = await http.get(
        Uri.parse('${GlobalConfig.apiHost}/barrio/filterBarrio?texto=$query'),
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        setState(() {
          _barrios =
              List<Map<String, dynamic>>.from(data); // Actualiza _barrios
          _barrioSuggestions =
              data.map<String>((item) => item['nombre'] as String).toList();
          _isLoadingBarrios = false;
        });
        logger.i('Barrios encontrados: $_barrios');
      } else {
        setState(() {
          _barrioSuggestions = [];
          _isLoadingBarrios = false;
        });
      }
    } catch (e) {
      logger.e('Error al buscar barrios: $e');
      setState(() {
        _barrioSuggestions = [];
        _isLoadingBarrios = false;
      });
    }
  }

  // Función para manejar cambios en el campo de barrio
  void _onBarrioChanged(String value) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      _searchBarrios(value);
    });
  }

  // Función para seleccionar un barrio de la lista
  void _selectBarrio(String barrioNombre) {
    logger.i('Intentando seleccionar el barrio: $barrioNombre');
    logger.i('Lista de barrios disponibles: $_barrios');

    // Buscar el ID del barrio seleccionado
    String? barrioId;
    for (var barrio in _barrios) {
      if (barrio['nombre'].toLowerCase() == barrioNombre.toLowerCase()) {
        barrioId = barrio['id'];
        break;
      }
    }

    setState(() {
      _neighborhoodController.text = barrioNombre; // Nombre del barrio
      _selectedBarrioId = barrioId; // ID del barrio
      _barrioSuggestions = [];
      _showBarrioSuggestions = false;

      // Log para depuración
      logger.i('Barrio seleccionado: $barrioNombre con ID: $_selectedBarrioId');
    });
  }

  Future<void> _fetchComunas() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      if (token == null) {
        logger.e('No token found for fetching comunas');
        return;
      }

      final response = await http.get(
        Uri.parse('${GlobalConfig.apiHost}/comuna-corregimiento'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final List<dynamic> data = json.decode(response.body);
        setState(() {
          _comunas = List<Map<String, dynamic>>.from(data);
          _filteredComunas = _comunas;
        });
      } else {
        logger.e('Error fetching comunas: ${response.statusCode}');
      }
    } catch (e) {
      logger.e('Exception fetching comunas: $e');
    }
  }

  Future<void> _fetchEtnias() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      if (token == null) {
        logger.e('No token found for fetching etnias');
        return;
      }

      final response = await http.get(
        Uri.parse('${GlobalConfig.apiHost}/etnia'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final List<dynamic> data = json.decode(response.body);
        setState(() {
          _etnias = List<Map<String, dynamic>>.from(data);
          _filteredEtnias = _etnias;
        });
      } else {
        logger.e('Error fetching etnias: ${response.statusCode}');
      }
    } catch (e) {
      logger.e('Exception fetching etnias: $e');
    }
  }

  Future<void> _fetchDiscapacidades() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      if (token == null) {
        logger.e('No token found for fetching discapacidades');
        return;
      }

      final response = await http.get(
        Uri.parse('${GlobalConfig.apiHost}/discapacidad'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final List<dynamic> data = json.decode(response.body);
        setState(() {
          _discapacidades = List<Map<String, dynamic>>.from(data);
          _filteredDiscapacidades = _discapacidades;
        });
      } else {
        logger.e('Error fetching discapacidades: ${response.statusCode}');
      }
    } catch (e) {
      logger.e('Exception fetching discapacidades: $e');
    }
  }

  Future<void> _fetchPoblacionesVulnerables() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      if (token == null) {
        logger.e('No token found for fetching poblaciones vulnerables');
        return;
      }

      final response = await http.get(
        Uri.parse('${GlobalConfig.apiHost}/vulnerabilidad'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final List<dynamic> data = json.decode(response.body);
        setState(() {
          _poblacionesVulnerables = List<Map<String, dynamic>>.from(data);
          _filteredPoblacionesVulnerables = _poblacionesVulnerables;
        });
      } else {
        logger.e(
            'Error fetching poblaciones vulnerables: ${response.statusCode}');
      }
    } catch (e) {
      logger.e('Exception fetching poblaciones vulnerables: $e');
    }
  }

  Future<void> _fetchEps() async {
    // Verificar si hay datos en caché y si son recientes
    final prefs = await SharedPreferences.getInstance();
    final epsCacheJson = prefs.getString('eps_cache');
    final lastFetchTime = prefs.getInt('last_fetch_eps') ?? 0;
    final now = DateTime.now().millisecondsSinceEpoch;
    
    // Si hay datos en caché y son de los últimos 60 minutos, úsalos
    if (epsCacheJson != null && now - lastFetchTime < 3600000) {
      try {
        final epsList = json.decode(epsCacheJson);
        setState(() {
          _epsList = List<String>.from(epsList);
        });
        return;
      } catch (e) {
        // Si hay error al decodificar, sigue con la petición
        logger.e('Error decodificando caché de EPS: $e');
      }
    }
    
    // Si no hay caché o expiró, hacer la petición
    try {
      final httpService = HttpService();
      final response = await httpService.get('/eps');
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final epsList = List<String>.from(data.map((item) => item['nombre']));
        
        // Guardar en caché
        await prefs.setString('eps_cache', json.encode(epsList));
        await prefs.setInt('last_fetch_eps', now);
        
        setState(() {
          _epsList = epsList;
        });
      } else {
        logger.e('Error fetching eps: ${response.statusCode}');
        // Si hay error, intentar usar caché aunque esté expirada
        if (epsCacheJson != null) {
          final epsList = json.decode(epsCacheJson);
          setState(() {
            _epsList = List<String>.from(epsList);
          });
        }
      }
    } catch (e) {
      logger.e('Error fetching eps: $e');
    }
  }

  Future<void> _fetchOcupaciones() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      if (token == null) {
        logger.e('No token found for fetching ocupaciones');
        return;
      }

      final httpService = HttpService();
      final response = await httpService.get(
        ('/situacion'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final List<dynamic> data = json.decode(response.body);
        setState(() {
          _ocupaciones = List<Map<String, dynamic>>.from(data);
          _filteredOcupaciones = _ocupaciones;
        });
      } else {
        logger.e('Error fetching ocupaciones: ${response.statusCode}');
      }
    } catch (e) {
      logger.e('Exception fetching ocupaciones: $e');
    }
  }

  // Métodos para filtrar listas
  void _filterBarrios(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredBarrios = _barrios;
      } else {
        _filteredBarrios = _barrios
            .where((barrio) => barrio['nombre']
                .toString()
                .toLowerCase()
                .contains(query.toLowerCase()))
            .toList();
      }
    });
  }

  void _filterComunas(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredComunas = _comunas;
      } else {
        _filteredComunas = _comunas
            .where((comuna) => comuna['nombre']
                .toString()
                .toLowerCase()
                .contains(query.toLowerCase()))
            .toList();
      }
    });
  }

  void _filterEtnias(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredEtnias = _etnias;
      } else {
        _filteredEtnias = _etnias
            .where((etnia) => etnia['nombre']
                .toString()
                .toLowerCase()
                .contains(query.toLowerCase()))
            .toList();
      }
    });
  }

  void _filterDiscapacidades(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredDiscapacidades = _discapacidades;
      } else {
        _filteredDiscapacidades = _discapacidades
            .where((discapacidad) => discapacidad['nombre']
                .toString()
                .toLowerCase()
                .contains(query.toLowerCase()))
            .toList();
      }
    });
  }

  void _filterPoblacionesVulnerables(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredPoblacionesVulnerables = _poblacionesVulnerables;
      } else {
        _filteredPoblacionesVulnerables = _poblacionesVulnerables
            .where((poblacion) => poblacion['nombre']
                .toString()
                .toLowerCase()
                .contains(query.toLowerCase()))
            .toList();
      }
    });
  }

  void _filterEps(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredEps = _eps;
      } else {
        _filteredEps = _eps
            .where((eps) => eps['nombre']
                .toString()
                .toLowerCase()
                .contains(query.toLowerCase()))
            .toList();
      }
    });
  }

  void _filterOcupaciones(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredOcupaciones = _ocupaciones;
      } else {
        _filteredOcupaciones = _ocupaciones
            .where((ocupacion) => ocupacion['nombre']
                .toString()
                .toLowerCase()
                .contains(query.toLowerCase()))
            .toList();
      }
    });
  }

  Future<void> _fetchUserProfile() async {
    // No need to check for userId since we're using the /one endpoint
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      if (token == null) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'No se encontró el token de autenticación';
        });
        return;
      }

      final httpService = HttpService();
      final response = await httpService.get(
        ('/datos-generales/one'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        // Verificar si la respuesta está vacía
        if (response.body.isEmpty) {
          setState(() {
            _isLoading = false;
            _errorMessage =
                'No se encontraron datos del perfil. Por favor complete su información para continuar.';
          });
          return;
        }

        try {
          final data = json.decode(response.body);
          logger.d('Profile data: $data');
          _populateFormFields(data);
        } catch (e) {
          setState(() {
            _errorMessage = 'Error al procesar los datos del perfil: $e';
          });
          logger.e(
              'Error parsing profile data: $e, Response body: ${response.body}');
        }
      } else {
        setState(() {
          _errorMessage = 'Error al cargar el perfil: ${response.statusCode}';
        });
        logger.e(
            'Error fetching profile: ${response.statusCode}, ${response.body}');
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Error de conexión: $e';
      });
      logger.e('Connection error: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _populateFormFields(Map<String, dynamic> data) {
    _nameController.text = data['name'] ?? '';
    _documentTypeController.text = data['documentType'] ?? '';
    _documentNumberController.text = data['documentNumber'] ?? '';
    _phoneNumberController.text = data['phoneNumber'] ?? '';
    _birthDateController.text = data['birthDate'] ?? '';
    _fechaExpedicionDocumentoController.text = data['fecha_expedicion_documento'] ?? '';
    _addressController.text = data['address'] ?? '';
    _neighborhoodController.text = data['barrio'] ?? '';
    // _comunaCorregimientoController.text = data['comunaCorregimiento'] ?? '';
    _etniaController.text = data['etnia'] ?? '';
    _discapacidadController.text = data['discapacidad'] ?? '';
    _genderController.text = data['gender'] ?? '';
    _poblacionVulnerableController.text = data['poblacionVulnerable'] ?? '';
    _nivelEducativoController.text = data['nivelEducativo'] ?? '';
    _ocupacionController.text = data['ocupacion'] ?? '';
    _regimenSaludController.text = data['regimenSalud'] ?? '';
    _epsController.text = data['eps'] ?? '';
    _grupoSanquineoController.text = data['grupoSanquineo'] ?? '';
    _contactoEmergenciaController.text = data['contactoEmergencia'] ?? '';
    _telefonoContactoController.text = data['telefonoContacto'] ?? '';
    // _selectedBarrioId = data['barrioId']['id']??{}; // ID del barrio
    // _zonaController.text = data['zona'] ?? '';

    // Si no hay un barrioId, intenta buscarlo en la lista de barrios
    // if (_selectedBarrioId == null && data['barrio'] != null) {
    //   for (var barrio in _barrios) {
    //     if (barrio['nombre'].toLowerCase() == data['barrio'].toLowerCase()) {
    //       _selectedBarrioId = barrio['id'];
    //       break;
    //     }
    //   }
    // }
    if (data['barrioId'] != null) {
      _selectedBarrioId =
          data['barrioId']['id']; // Extraer el ID del objeto barrioId
    } else if (data['barrio'] != null) {
      // Buscar el ID del barrio en la lista de barrios
      for (var barrio in _barrios) {
        if (barrio['nombre'].toLowerCase() == data['barrio'].toLowerCase()) {
          _selectedBarrioId = barrio['id'];
          break;
        }
      }
    } else {
      _selectedBarrioId = null; // Si no hay datos, inicializar como null
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }

  Future<void> _updateProfile() async {
  if (_formKey.currentState?.validate() != true) return;

  if (_selectedBarrioId == null) {
    _showError('Por favor selecciona un barrio válido');
    return;
  }

  setState(() {
    _isSaving = true;
    _errorMessage = null;
  });

  try {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    if (token == null) {
      setState(() {
        _isSaving = false;
        _errorMessage = 'No se encontró el token de autenticación';
      });
      return;
    }

    // Crear el payload con los datos del formulario
    final Map<String, dynamic> payload = {
      'name': _nameController.text,
      'documentType': _documentTypeController.text,
      'documentNumber': _documentNumberController.text,
      'phoneNumber': _phoneNumberController.text,
      'birthDate': _birthDateController.text,
      'address': _addressController.text,
      'barrio': _neighborhoodController.text, // Nombre del barrio
      'barrioId': _selectedBarrioId, // ID del barrio
      'etnia': _etniaController.text,
      'discapacidad': _discapacidadController.text,
      'gender': _genderController.text,
      'poblacionVulnerable': _poblacionVulnerableController.text,
      'nivelEducativo': _nivelEducativoController.text,
      'ocupacion': _ocupacionController.text,
      'regimenSalud': _regimenSaludController.text,
      'eps': _epsController.text,
      'grupoSanquineo': _grupoSanquineoController.text,
      'contactoEmergencia': _contactoEmergenciaController.text,
      'telefonoContacto': _telefonoContactoController.text,
      'fecha_expedicion_documento': _fechaExpedicionDocumentoController.text.isNotEmpty
          ? DateTime.parse(_fechaExpedicionDocumentoController.text).toIso8601String()
          : null,
    };

    logger.i('Payload a enviar: $payload');

    // Verificar si el usuario ya tiene datos de perfil
    final checkResponse = await http.get(
      Uri.parse('${GlobalConfig.apiHost}/datos-generales/one'),
      headers: {'Authorization': 'Bearer $token'},
    );

    // Determinar si es necesario crear o actualizar
    final bool isCreating = checkResponse.statusCode != 200 || 
                          checkResponse.body.isEmpty || 
                          json.decode(checkResponse.body).isEmpty;

    logger.i('Es necesario crear un nuevo registro: $isCreating');

    // Elegir el endpoint adecuado según si vamos a crear o actualizar
    final http.Response response;
    if (isCreating) {
      // Crear un nuevo registro
      response = await http.post(
        Uri.parse('${GlobalConfig.apiHost}/datos-generales'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: json.encode(payload),
      );
    } else {
      // Actualizar registro existente
      response = await http.patch(
        Uri.parse('${GlobalConfig.apiHost}/datos-generales'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: json.encode(payload),
      );
    }

    if (response.statusCode == 200 || response.statusCode == 201) {
      logger.i('Perfil ${isCreating ? "creado" : "actualizado"} correctamente');
      
      // Guardar fecha_expedicion_documento en SharedPreferences
      final fechaExpedicion = _fechaExpedicionDocumentoController.text;
      if (fechaExpedicion.isNotEmpty) {
        await prefs.setString('fecha_expedicion_documento', fechaExpedicion);
      }
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('✅ Perfil ${isCreating ? "creado" : "actualizado"} correctamente'),
          backgroundColor: Colors.green,
        ),
      );
      
      // Navegar al inicio después de 1 segundo
      Future.delayed(const Duration(seconds: 1), () {
        if (mounted) {
          Navigator.of(context).pushNamedAndRemoveUntil(Rutes.home, (route) => false);
        }
      });
    } else {
      logger.e('Error al ${isCreating ? "crear" : "actualizar"} el perfil: ${response.statusCode}, ${response.body}');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ Error al ${isCreating ? "crear" : "actualizar"} el perfil: ${response.body}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  } catch (e) {
    logger.e('Error de conexión: $e');
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('⚠️ Error de conexión: $e'),
        backgroundColor: Colors.orange,
      ),
    );
  } finally {
    setState(() {
      _isSaving = false;
    });
  }
}

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _birthDateController.text.isNotEmpty
          ? DateTime.parse(_birthDateController.text)
          : DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
    );

    if (picked != null) {
      setState(() {
        _birthDateController.text =
            "${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}";
      });
    }
  }

  Future<void> _selectExpedicionDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _fechaExpedicionDocumentoController.text.isNotEmpty
          ? DateTime.parse(_fechaExpedicionDocumentoController.text)
          : DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
    );

    if (picked != null) {
      setState(() {
        _fechaExpedicionDocumentoController.text =
            "${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}";
      });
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
          title: const Text('Actualizar Perfil',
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
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null &&
                  !_errorMessage!.contains('No se encontraron datos del perfil')
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Text(
                          _errorMessage!,
                          style: const TextStyle(color: Colors.red),
                          textAlign: TextAlign.center,
                        ),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: _fetchUserProfile,
                        child: const Text('Reintentar'),
                      ),
                    ],
                  ),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(16.0),
                  child: Form(
                    key: _formKey,
                    child: Card(
                      elevation: 4,
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Mostrar mensaje informativo si no hay datos de perfil
                            if (_errorMessage != null &&
                                _errorMessage!.contains(
                                    'No se encontraron datos del perfil'))
                              Container(
                                padding: const EdgeInsets.all(12),
                                margin: const EdgeInsets.only(bottom: 16),
                                decoration: BoxDecoration(
                                  color: Colors.blue.shade50,
                                  borderRadius: BorderRadius.circular(4),
                                  border:
                                      Border.all(color: Colors.blue.shade200),
                                ),
                                child: Column(
                                  children: [
                                    Text(
                                      'No se encontraron datos del perfil. Por favor complete su información para continuar.',
                                      style: TextStyle(
                                          color: Colors.blue.shade800),
                                      textAlign: TextAlign.center,
                                    ),
                                    const SizedBox(height: 8),
                                    const Text(
                                      'Complete el formulario a continuación y presione "Crear Perfil".',
                                      style: TextStyle(
                                          fontWeight: FontWeight.bold),
                                      textAlign: TextAlign.center,
                                    ),
                                  ],
                                ),
                              )
                            else if (_errorMessage != null)
                              Container(
                                padding: const EdgeInsets.all(8),
                                margin: const EdgeInsets.only(bottom: 16),
                                decoration: BoxDecoration(
                                  color: Colors.red.shade50,
                                  borderRadius: BorderRadius.circular(4),
                                  border:
                                      Border.all(color: Colors.red.shade200),
                                ),
                                child: Text(
                                  _errorMessage!,
                                  style: TextStyle(color: Colors.red.shade800),
                                ),
                              ),

                            const Text(
                              'Información Personal',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 16),

                            // Nombre completo
                            TextFormField(
                              controller: _nameController,
                              decoration: const InputDecoration(
                                labelText: 'Nombre Completo',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.person),
                              ),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Por favor ingresa tu nombre';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),

                            // Tipo de documento
                            DropdownButtonFormField<String>(
                              value: _documentTypes
                                      .contains(_documentTypeController.text)
                                  ? _documentTypeController.text
                                  : null,
                              decoration: const InputDecoration(
                                labelText: 'Tipo de Documento',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.badge),
                              ),
                              items: _documentTypes.map((String type) {
                                return DropdownMenuItem<String>(
                                  value: type,
                                  child: Text(type),
                                );
                              }).toList(),
                              onChanged: (String? newValue) {
                                if (newValue != null) {
                                  setState(() {
                                    _documentTypeController.text = newValue;
                                  });
                                }
                              },
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Por favor selecciona un tipo de documento';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),

                            // Número de documento
                            TextFormField(
                              controller: _documentNumberController,
                              decoration: const InputDecoration(
                                labelText: 'Número de Documento',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.credit_card),
                              ),
                              keyboardType: TextInputType.number,
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Por favor ingresa tu número de documento';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),

                            // Número de teléfono
                            TextFormField(
                              controller: _phoneNumberController,
                              decoration: const InputDecoration(
                                labelText: 'Número de Teléfono',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.phone),
                              ),
                              keyboardType: TextInputType.phone,
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Por favor ingresa tu número de teléfono';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),

                            // Fecha de nacimiento
                            TextFormField(
                              controller: _birthDateController,
                              decoration: InputDecoration(
                                labelText: 'Fecha de Nacimiento',
                                border: const OutlineInputBorder(),
                                prefixIcon: const Icon(Icons.calendar_today),
                                suffixIcon: IconButton(
                                  icon: const Icon(Icons.calendar_month),
                                  onPressed: () => _selectDate(context),
                                ),
                              ),
                              readOnly: true,
                              onTap: () => _selectDate(context),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Por favor selecciona tu fecha de nacimiento';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),

                            // Fecha de Expedición de Documento
                            TextFormField(
                              controller: _fechaExpedicionDocumentoController,
                              decoration: InputDecoration(
                                labelText: 'Fecha de Expedición del Documento',
                                border: const OutlineInputBorder(),
                                prefixIcon: const Icon(Icons.calendar_today),
                                suffixIcon: IconButton(
                                  icon: const Icon(Icons.calendar_month),
                                  onPressed: () => _selectExpedicionDate(context),
                                ),
                              ),
                              readOnly: true,
                              onTap: () => _selectExpedicionDate(context),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Por favor selecciona la fecha de expedición del documento';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),

                            // Género
                            DropdownButtonFormField<String>(
                              value: _genderOptions
                                      .contains(_genderController.text)
                                  ? _genderController.text
                                  : null,
                              decoration: const InputDecoration(
                                labelText: 'Género',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.people),
                              ),
                              items: _genderOptions.map((String gender) {
                                return DropdownMenuItem<String>(
                                  value: gender,
                                  child: Text(gender),
                                );
                              }).toList(),
                              onChanged: (String? newValue) {
                                if (newValue != null) {
                                  setState(() {
                                    _genderController.text = newValue;
                                  });
                                }
                              },
                            ),
                            const SizedBox(height: 24),

                            const Text(
                              'Dirección y Ubicación',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 16),

                            // Dirección
                            TextFormField(
                              controller: _addressController,
                              decoration: const InputDecoration(
                                labelText: 'Dirección',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.home),
                              ),
                            ),
                            const SizedBox(height: 16),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                TextFormField(
                                  controller: _neighborhoodController,
                                  decoration: InputDecoration(
                                    labelText: 'Barrio - Vereda',
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    prefixIcon: const Icon(Icons.location_city),
                                    suffixIcon: _isLoadingBarrios
                                        ? const SizedBox(
                                            width: 20,
                                            height: 20,
                                            child: Center(
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                              ),
                                            ),
                                          )
                                        : null,
                                  ),
                                  onChanged: _onBarrioChanged,
                                  validator: _validateRequired,
                                  onTap: () {
                                    if (_neighborhoodController
                                        .text.isNotEmpty) {
                                      _searchBarrios(
                                          _neighborhoodController.text);
                                    }
                                  },
                                ),
                                if (_showBarrioSuggestions &&
                                    _barrioSuggestions.isNotEmpty)
                                  Container(
                                    margin: const EdgeInsets.only(top: 4),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      border: Border.all(
                                          color: Colors.grey.shade300),
                                      borderRadius: BorderRadius.circular(8),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withOpacity(0.1),
                                          blurRadius: 4,
                                          offset: const Offset(0, 2),
                                        ),
                                      ],
                                    ),
                                    constraints:
                                        const BoxConstraints(maxHeight: 200),
                                    child: ListView.builder(
                                      shrinkWrap: true,
                                      itemCount: _barrioSuggestions.length,
                                      itemBuilder: (context, index) {
                                        return ListTile(
                                          title:
                                              Text(_barrioSuggestions[index]),
                                          onTap: () {
                                            _selectBarrio(
                                                _barrioSuggestions[index]);
                                          },
                                        );
                                      },
                                    ),
                                  ),
                              ],
                            ),

                            // Barrio
                            // TextFormField(
                            //   controller: _barrioController,
                            //   focusNode: _barrioFocusNode,
                            //   decoration: const InputDecoration(
                            //     labelText: 'Barrio',
                            //     border: OutlineInputBorder(),
                            //     prefixIcon: Icon(Icons.location_city),
                            //   ),
                            //   onChanged: (value) {
                            //     _filterBarrios(value);
                            //   },
                            // ),
                            if (_barrioFocusNode.hasFocus &&
                                _filteredBarrios.isNotEmpty)
                              Container(
                                constraints: BoxConstraints(maxHeight: 200),
                                child: ListView.builder(
                                  itemCount: _filteredBarrios.length,
                                  itemBuilder: (context, index) {
                                    return ListTile(
                                      title: Text(
                                          _filteredBarrios[index]['nombre']),
                                      onTap: () {
                                        setState(() {
                                          _neighborhoodController.text =
                                              _filteredBarrios[index]['nombre'];
                                          _filteredBarrios = [];
                                        });
                                        _barrioFocusNode.unfocus();
                                      },
                                    );
                                  },
                                ),
                              ),
                            const SizedBox(height: 16),

                            // Comuna/Corregimiento
                            // TextFormField(
                            //   controller: _comunaCorregimientoController,
                            //   focusNode: _comunaFocusNode,
                            //   decoration: const InputDecoration(
                            //     labelText: 'Comuna/Corregimiento',
                            //     border: OutlineInputBorder(),
                            //     prefixIcon: Icon(Icons.location_on),
                            //   ),
                            //   onChanged: (value) {
                            //     _filterComunas(value);
                            //   },
                            // ),
                            // if (_comunaFocusNode.hasFocus && _filteredComunas.isNotEmpty)
                            //   Container(
                            //     constraints: BoxConstraints(maxHeight: 200),
                            //     child: ListView.builder(
                            //       itemCount: _filteredComunas.length,
                            //       itemBuilder: (context, index) {
                            //         return ListTile(
                            //           title: Text(_filteredComunas[index]['nombre']),
                            //           onTap: () {
                            //             setState(() {
                            //               _comunaCorregimientoController.text = _filteredComunas[index]['nombre'];
                            //               _filteredComunas = [];
                            //             });
                            //             _comunaFocusNode.unfocus();
                            //           },
                            //         );
                            //       },
                            //     ),
                            //   ),
                            const SizedBox(height: 24),

                            const Text(
                              'Información Adicional',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 16),

                            // Etnia
                            // TextFormField(
                            //   controller: _etniaController,
                            //   focusNode: _etniaFocusNode,
                            //   decoration: const InputDecoration(
                            //     labelText: 'Etnia',
                            //     border: OutlineInputBorder(),
                            //     prefixIcon: Icon(Icons.diversity_3),
                            //   ),
                            //   onChanged: (value) {
                            //     _filterEtnias(value);
                            //   },
                            // ),

                            DropdownButtonFormField<String>(
                              isExpanded: true,
                              value: _etniaController.text.isNotEmpty
                                  ? _etniaController.text
                                  : null,
                              decoration: const InputDecoration(
                                labelText: 'Etnia',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.diversity_3),
                              ),
                              items: _etnias.map((etnia) {
                                return DropdownMenuItem<String>(
                                  value: etnia['nombre'],
                                  child: Text(etnia['nombre']),
                                );
                              }).toList(),
                              onChanged: (String? newValue) {
                                if (newValue != null) {
                                  setState(() {
                                    _etniaController.text = newValue;
                                  });
                                }
                              },
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Por favor selecciona una etnia';
                                }
                                return null;
                              },
                            ),
                            // if (_etniaFocusNode.hasFocus && _filteredEtnias.isNotEmpty)
                            //   Container(
                            //     constraints: BoxConstraints(maxHeight: 200),
                            //     child: ListView.builder(
                            //       itemCount: _filteredEtnias.length,
                            //       itemBuilder: (context, index) {
                            //         return ListTile(
                            //           title: Text(_filteredEtnias[index]['nombre']),
                            //           onTap: () {
                            //             setState(() {
                            //               _etniaController.text = _filteredEtnias[index]['nombre'];
                            //               _filteredEtnias = [];
                            //             });
                            //             _etniaFocusNode.unfocus();
                            //           },
                            //         );
                            //       },
                            //     ),
                            //   ),
                            const SizedBox(height: 16),

                            // Discapacidad
                            // TextFormField(
                            //   controller: _discapacidadController,
                            //   focusNode: _discapacidadFocusNode,
                            //   decoration: const InputDecoration(
                            //     labelText: 'Discapacidad',
                            //     border: OutlineInputBorder(),
                            //     prefixIcon: Icon(Icons.accessible),
                            //   ),
                            //   onChanged: (value) {
                            //     _filterDiscapacidades(value);
                            //   },
                            // ),
                            // if (_discapacidadFocusNode.hasFocus && _filteredDiscapacidades.isNotEmpty)
                            //   Container(
                            //     constraints: BoxConstraints(maxHeight: 200),
                            //     child: ListView.builder(
                            //       itemCount: _filteredDiscapacidades.length,
                            //       itemBuilder: (context, index) {
                            //         return ListTile(
                            //           title: Text(_filteredDiscapacidades[index]['nombre']),
                            //           onTap: () {
                            //             setState(() {
                            //               _discapacidadController.text = _filteredDiscapacidades[index]['nombre'];
                            //               _filteredDiscapacidades = [];
                            //             });
                            //             _discapacidadFocusNode.unfocus();
                            //           },
                            //         );
                            //       },
                            //     ),
                            //   ),

                            DropdownButtonFormField<String>(
                              isExpanded: true,
                              value: _discapacidadController.text.isNotEmpty
                                  ? _discapacidadController.text
                                  : null,
                              decoration: const InputDecoration(
                                labelText: 'Discapacidad',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.accessible),
                              ),
                              items: _discapacidades.map((discapacidad) {
                                return DropdownMenuItem<String>(
                                  value: discapacidad['nombre'],
                                  child: Text(discapacidad['nombre']),
                                );
                              }).toList(),
                              onChanged: (String? newValue) {
                                if (newValue != null) {
                                  setState(() {
                                    _discapacidadController.text = newValue;
                                  });
                                }
                              },
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Por favor selecciona una discapacidad';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),

                            

                            DropdownButtonFormField<String>(
                              isExpanded: true,
                              value:
                                  _poblacionVulnerableController.text.isNotEmpty
                                      ? _poblacionVulnerableController.text
                                      : null,
                              decoration: const InputDecoration(
                                labelText: 'Población Vulnerable',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.people_alt),
                              ),
                              items: _poblacionesVulnerables.map((poblacion) {
                                return DropdownMenuItem<String>(
                                  value: poblacion['nombre'],
                                  child: Text(poblacion['nombre']),
                                );
                              }).toList(),
                              onChanged: (String? newValue) {
                                if (newValue != null) {
                                  setState(() {
                                    _poblacionVulnerableController.text =
                                        newValue;
                                  });
                                }
                              },
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Por favor selecciona una población vulnerable';
                                }
                                return null;
                              },
                            ),

                            const SizedBox(height: 16),

                            // Nivel Educativo
                            DropdownButtonFormField<String>(
                              value: _educationLevels
                                      .contains(_nivelEducativoController.text)
                                  ? _nivelEducativoController.text
                                  : null,
                              decoration: const InputDecoration(
                                labelText: 'Nivel Educativo',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.school),
                              ),
                              items: _educationLevels.map((String level) {
                                return DropdownMenuItem<String>(
                                  value: level,
                                  child: Text(level),
                                );
                              }).toList(),
                              onChanged: (String? newValue) {
                                if (newValue != null) {
                                  setState(() {
                                    _nivelEducativoController.text = newValue;
                                  });
                                }
                              },
                            ),
                            const SizedBox(height: 16),

                            // Ocupación
                            TextFormField(
                              controller: _ocupacionController,
                              focusNode: _ocupacionFocusNode,
                              decoration: const InputDecoration(
                                labelText: 'Ocupación',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.work),
                              ),
                              onChanged: (value) {
                                _filterOcupaciones(value);
                              },
                            ),
                            if (_ocupacionFocusNode.hasFocus &&
                                _filteredOcupaciones.isNotEmpty)
                              Container(
                                constraints: BoxConstraints(maxHeight: 200),
                                child: ListView.builder(
                                  itemCount: _filteredOcupaciones.length,
                                  itemBuilder: (context, index) {
                                    return ListTile(
                                      title: Text(_filteredOcupaciones[index]
                                          ['nombre']),
                                      onTap: () {
                                        setState(() {
                                          _ocupacionController.text =
                                              _filteredOcupaciones[index]
                                                  ['nombre'];
                                          _filteredOcupaciones = [];
                                        });
                                        _ocupacionFocusNode.unfocus();
                                      },
                                    );
                                  },
                                ),
                              ),
                            const SizedBox(height: 24),

                            const Text(
                              'Información de Salud',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 16),

                            // Régimen de Salud
                            DropdownButtonFormField<String>(
                              value: _regimenOptions
                                      .contains(_regimenSaludController.text)
                                  ? _regimenSaludController.text
                                  : null,
                              decoration: const InputDecoration(
                                labelText: 'Régimen de Salud',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.health_and_safety),
                              ),
                              items: _regimenOptions.map((String regimen) {
                                return DropdownMenuItem<String>(
                                  value: regimen,
                                  child: Text(regimen),
                                );
                              }).toList(),
                              onChanged: (String? newValue) {
                                if (newValue != null) {
                                  setState(() {
                                    _regimenSaludController.text = newValue;
                                  });
                                }
                              },
                            ),
                            const SizedBox(height: 16),

                            // EPS
                            TextFormField(
                              controller: _epsController,
                              focusNode: _epsFocusNode,
                              decoration: const InputDecoration(
                                labelText: 'EPS',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.local_hospital),
                              ),
                              onChanged: (value) {
                                _filterEps(value);
                              },
                            ),
                            if (_epsFocusNode.hasFocus &&
                                _filteredEps.isNotEmpty)
                              Container(
                                constraints: BoxConstraints(maxHeight: 200),
                                child: ListView.builder(
                                  itemCount: _filteredEps.length,
                                  itemBuilder: (context, index) {
                                    return ListTile(
                                      title:
                                          Text(_filteredEps[index]['nombre']),
                                      onTap: () {
                                        setState(() {
                                          _epsController.text =
                                              _filteredEps[index]['nombre'];
                                          _filteredEps = [];
                                        });
                                        _epsFocusNode.unfocus();
                                      },
                                    );
                                  },
                                ),
                              ),
                            const SizedBox(height: 16),

                            // Grupo Sanguíneo
                            DropdownButtonFormField<String>(
                              value: _bloodTypes
                                      .contains(_grupoSanquineoController.text)
                                  ? _grupoSanquineoController.text
                                  : null,
                              decoration: const InputDecoration(
                                labelText: 'Grupo Sanguíneo',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.bloodtype),
                              ),
                              items: _bloodTypes.map((String type) {
                                return DropdownMenuItem<String>(
                                  value: type,
                                  child: Text(type),
                                );
                              }).toList(),
                              onChanged: (String? newValue) {
                                if (newValue != null) {
                                  setState(() {
                                    _grupoSanquineoController.text = newValue;
                                  });
                                }
                              },
                            ),
                            const SizedBox(height: 24),

                            const Text(
                              'Contacto de Emergencia',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 16),

                            // Contacto de Emergencia
                            TextFormField(
                              controller: _contactoEmergenciaController,
                              decoration: const InputDecoration(
                                labelText: 'Nombre del Contacto',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.contact_phone),
                              ),
                            ),
                            const SizedBox(height: 16),

                            // Teléfono de Contacto
                            TextFormField(
                              controller: _telefonoContactoController,
                              decoration: const InputDecoration(
                                labelText: 'Teléfono del Contacto',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.phone_enabled),
                              ),
                              keyboardType: TextInputType.phone,
                            ),
                            const SizedBox(height: 24),

                            // DropdownButtonFormField<String>(
                            //   value: _zonaOption.contains(_zonaController.text)
                            //       ? _zonaController.text
                            //       : null,
                            //   decoration: const InputDecoration(
                            //     labelText: 'Zona',
                            //     border: OutlineInputBorder(),
                            //     prefixIcon: Icon(Icons.bloodtype),
                            //   ),
                            //   items: _zonaOption.map((String type) {
                            //     return DropdownMenuItem<String>(
                            //       value: type,
                            //       child: Text(type),
                            //     );
                            //   }).toList(),
                            //   onChanged: (String? newValue) {
                            //     if (newValue != null) {
                            //       setState(() {
                            //         _zonaController.text = newValue;
                            //       });
                            //     }
                            //   },
                            // ),

                            const SizedBox(height: 16),

                            // Botón de guardar - Cambia el texto según si estamos creando o actualizando
                            ElevatedButton.icon(
                              onPressed: _isSaving ? null : _updateProfile,
                              icon: _isSaving
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Icon(Icons.save),
                              label: Text(_isSaving
                                  ? 'Guardando...'
                                  : (_errorMessage != null &&
                                          _errorMessage!.contains(
                                              'No se encontraron datos del perfil'))
                                      ? 'Crear Perfil'
                                      : 'Guardar Cambios'),
                              style: ElevatedButton.styleFrom(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                                backgroundColor: (_errorMessage != null &&
                                        _errorMessage!.contains(
                                            'No se encontraron datos del perfil'))
                                    ? Colors.green
                                    : null,
                              ),
                            ),
                            const SizedBox(height: 16),

                            // Botón para recargar datos - Solo mostrar si no estamos creando un perfil nuevo
                            if (!(_errorMessage != null &&
                                _errorMessage!.contains(
                                    'No se encontraron datos del perfil')))
                              TextButton.icon(
                                onPressed: _isLoading || _isSaving
                                    ? null
                                    : _fetchUserProfile,
                                icon: const Icon(Icons.refresh),
                                label: const Text('Recargar Datos'),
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


// // ignore_for_file: use_build_context_synchronously

// ignore_for_file: use_build_context_synchronously

import 'dart:async';
import 'dart:convert';
import 'package:fitness/utils/http_service.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart'; // Para formatear fechas y usar DatePicker
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/config.dart';
import 'auth_service.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  // Llave para el formulario
  final _formKey = GlobalKey<FormState>();
  
  // Controladores de texto para cada campo
  final _emailController = TextEditingController();
  final _fullNameController = TextEditingController();
  final _documentTypeController = TextEditingController();
  final _documentNumberController = TextEditingController();
  final _phoneNumberController = TextEditingController();
  final _birthDateController =
      TextEditingController(); // Para mostrar la fecha en texto
  final _fechaExpedicionDocumentoController = TextEditingController(); // Para la fecha de expedición
  final _genderController = TextEditingController();
  final _addressController = TextEditingController();
  final _neighborhoodController = TextEditingController();
  final _dataBarrioIdController = TextEditingController();
  final _communeController = TextEditingController();
  final _ethnicityController = TextEditingController();
  final _conditionController = TextEditingController();
  final _educationLevelController = TextEditingController();
  // final _descriptionController = TextEditingController();
  final _healthRegimeController = TextEditingController();
  final _epsController = TextEditingController();
  final _bloodTypeController = TextEditingController();
  final _emergencyContactNameController = TextEditingController();
  final _emergencyContactPhoneController = TextEditingController();
  final _poblacionVulnerableController = TextEditingController();
  final _zonaController = TextEditingController();

  // Servicio de autenticación
  final _authService = AuthService();

  // Para controlar el estado de carga
  bool _isLoading = false;

  // Para almacenar la fecha de nacimiento como DateTime
  DateTime? _selectedBirthDate;
  DateTime? _selectedExpedicionDate;

  // Añade esta variable de estado para almacenar la lista completa de barrios
  List<Map<String, dynamic>> _barrios = [];
  List<Map<String, dynamic>> _etnias = [];
  List<Map<String, dynamic>> _discapacidades = [];
  List<Map<String, dynamic>> _nivelesEducacion = [];
  List<Map<String, dynamic>> _regimenesSalud = [];
  List<Map<String, dynamic>> _epsList = [];
  List<Map<String, dynamic>> _poblacionesVulnerables = [];
  
  // Variables para campos personalizados
  bool _showCustomEthnicity = false;
  bool _showCustomCondition = false;
  bool _showCustomEps = false;
  final _customEthnicityController = TextEditingController();
  final _customConditionController = TextEditingController();
  final _customEpsController = TextEditingController();
  
  // Variables para el autocompletado de barrios
  List<String> _barrioSuggestions = [];
  bool _isLoadingBarrios = false;
  Timer? _debounce;
  bool _showBarrioSuggestions = false;

  bool _isLoadingEtnias = false;
  bool _isLoadingDiscapacidades = false;
  bool _isLoadingEducacion = false;
  bool _isLoadingRegimenes = false;
  bool _isLoadingEps = false;
  bool _isLoadingPoblacionVulnerable = false;
  
  // Variables para las comunas
  // List<Map<String, dynamic>> _comunas = [];
  // bool _isLoadingComunas = false;

  @override
  void initState() {
    super.initState();
    // _fetchComunas(); // Cargar las comunas al iniciar
     _fetchEtnias(); // Cargar etnias
    _fetchDiscapacidades(); // Cargar discapacidades
    _fetchNivelesEducacion(); // Cargar niveles de educación
    _fetchRegimenesSalud(); // Cargar regímenes de salud
    _fetchEps(); // Cargar EPS
    _fetchPoblacionesVulnerables(); // Cargar poblaciones vulnerables
  }

  // Validaciones básicas
  String? _validateRequired(String? value) {
    if (value == null || value.isEmpty) {
      return 'Campo requerido';
    }
    return null;
  }

  String? _validateEmail(String? value) {
    if (value == null || value.isEmpty) {
      return 'Ingresa tu correo';
    }
    if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(value)) {
      return 'Correo inválido';
    }
    return null;
  }


   // Función para cargar las etnias
  Future<void> _fetchEtnias() async {
    setState(() {
      _isLoadingEtnias = true;
    });

    try {
      final httpService = HttpService();
      final response = await httpService.get(
        '/etnia',
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final List<dynamic> data = json.decode(response.body);
        setState(() {
          _etnias = List<Map<String, dynamic>>.from(data);
          _isLoadingEtnias = false;
        });
      } else {
        setState(() {
          _isLoadingEtnias = false;
        });
        logger.d('Error al cargar etnias: ${response.statusCode}');
      }
    } catch (e) {
      setState(() {
        _isLoadingEtnias = false;
      });
      logger.d('Error al cargar etnias: $e');
    }
  }

  // Función para cargar las discapacidades
  Future<void> _fetchDiscapacidades() async {
    setState(() {
      _isLoadingDiscapacidades = true;
    });

    try {
      final httpService = HttpService();
      final response = await httpService.get(
        '/discapacidad'
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final List<dynamic> data = json.decode(response.body);
        setState(() {
          _discapacidades = List<Map<String, dynamic>>.from(data);
          _isLoadingDiscapacidades = false;
        });
      } else {
        setState(() {
          _isLoadingDiscapacidades = false;
        });
        logger.d('Error al cargar discapacidades: ${response.statusCode}');
      }
    } catch (e) {
      setState(() {
        _isLoadingDiscapacidades = false;
      });
      logger.d('Error al cargar discapacidades: $e');
    }
  }

  Widget _buildEtniaDropdown() {
    return _isLoadingEtnias
        ? Container(
            height: 60,
            decoration: BoxDecoration(
              color: Colors.grey[200],
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Center(child: CircularProgressIndicator()),
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DropdownButtonFormField<String>(
                value: _showCustomEthnicity ? null : _ethnicityController.text.isNotEmpty ? _ethnicityController.text : null,
                decoration: InputDecoration(
                  labelText: "Etnia",
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  filled: true,
                  fillColor: Colors.grey[200],
                  prefixIcon: const Icon(Icons.people, color: Colors.brown),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                ),
                isExpanded: true,
                icon: const Icon(Icons.arrow_drop_down, color: Colors.deepPurple),
                dropdownColor: Colors.white,
                menuMaxHeight: 300,
                style: const TextStyle(color: Colors.black87, fontSize: 16),
                items: [
                  ..._etnias.map((etnia) {
                    return DropdownMenuItem<String>(
                      value: etnia['nombre'] as String,
                      child: Text(
                        etnia['nombre'] as String,
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  }).toList(),
                  const DropdownMenuItem<String>(
                    value: "Otro",
                    child: Text("Otro"),
                  ),
                ],
                onChanged: (String? newValue) {
                  setState(() {
                    if (newValue == "Otro") {
                      _showCustomEthnicity = true;
                      // No actualizamos _ethnicityController aquí
                    } else if (newValue != null) {
                      _showCustomEthnicity = false;
                      _ethnicityController.text = newValue;
                    }
                  });
                },
                validator: (value) {
                  if (!_showCustomEthnicity && (value == null || value.isEmpty)) {
                    return 'Campo requerido';
                  }
                  return null;
                },
              ),
              if (_showCustomEthnicity)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: TextFormField(
                    controller: _customEthnicityController,
                    decoration: InputDecoration(
                      labelText: 'Especificar Etnia',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onChanged: (value) {
                      _ethnicityController.text = value;
                    },
                    validator: _validateRequired,
                  ),
                ),
            ],
          );
  }

  Widget _buildDiscapacidadDropdown() {
    return _isLoadingDiscapacidades
        ? Container(
            height: 60,
            decoration: BoxDecoration(
              color: Colors.grey[200],
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Center(child: CircularProgressIndicator()),
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DropdownButtonFormField<String>(
                value: _showCustomCondition ? null : _conditionController.text.isNotEmpty ? _conditionController.text : null,
                decoration: InputDecoration(
                  labelText: "Condición (discapacidad)",
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  filled: true,
                  fillColor: Colors.grey[200],
                  prefixIcon: const Icon(Icons.accessibility, color: Colors.blue),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                ),
                isExpanded: true,
                icon: const Icon(Icons.arrow_drop_down, color: Colors.deepPurple),
                dropdownColor: Colors.white,
                menuMaxHeight: 300,
                style: const TextStyle(color: Colors.black87, fontSize: 16),
                items: [
                  ..._discapacidades.map((discapacidad) {
                    return DropdownMenuItem<String>(
                      value: discapacidad['nombre'] as String,
                      child: Text(
                        discapacidad['nombre'] as String,
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  }).toList(),
                  const DropdownMenuItem<String>(
                    value: "Otro",
                    child: Text("Otro"),
                  ),
                ],
                onChanged: (String? newValue) {
                  setState(() {
                    if (newValue == "Otro") {
                      _showCustomCondition = true;
                      // No actualizamos _conditionController aquí
                    } else if (newValue != null) {
                      _showCustomCondition = false;
                      _conditionController.text = newValue;
                    }
                  });
                },
                validator: (value) {
                  if (!_showCustomCondition && (value == null || value.isEmpty)) {
                    return 'Campo requerido';
                  }
                  return null;
                },
              ),
              if (_showCustomCondition)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: TextFormField(
                    controller: _customConditionController,
                    decoration: InputDecoration(
                      labelText: 'Especificar Condición',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onChanged: (value) {
                      _conditionController.text = value;
                    },
                    validator: _validateRequired,
                  ),
                ),
            ],
          );
  }

  // Función para cargar los niveles de educación
  Future<void> _fetchNivelesEducacion() async {
    setState(() {
      _isLoadingEducacion = true;
    });

    try {
      final response = await http.get(
        Uri.parse('${GlobalConfig.apiHost}/educacion'),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final List<dynamic> data = json.decode(response.body);
        setState(() {
          _nivelesEducacion = List<Map<String, dynamic>>.from(data);
          _isLoadingEducacion = false;
        });
      } else {
        setState(() {
          _isLoadingEducacion = false;
        });
        logger.d('Error al cargar niveles de educación: ${response.statusCode}');
      }
    } catch (e) {
      setState(() {
        _isLoadingEducacion = false;
      });
      logger.d('Error al cargar niveles de educación: $e');
    }
  }

  // Función para cargar los regímenes de salud
  Future<void> _fetchRegimenesSalud() async {
    setState(() {
      _isLoadingRegimenes = true;
    });

    try {
      final response = await http.get(
        Uri.parse('${GlobalConfig.apiHost}/regimen'),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final List<dynamic> data = json.decode(response.body);
        setState(() {
          _regimenesSalud = List<Map<String, dynamic>>.from(data);
          _isLoadingRegimenes = false;
        });
      } else {
        setState(() {
          _isLoadingRegimenes = false;
        });
        logger.d('Error al cargar regímenes de salud: ${response.statusCode}');
      }
    } catch (e) {
      setState(() {
        _isLoadingRegimenes = false;
      });
      logger.d('Error al cargar regímenes de salud: $e');
    }
  }

  // Función para cargar las EPS
  Future<void> _fetchEps() async {
    setState(() {
      _isLoadingEps = true;
    });

    try {
      final response = await http.get(
        Uri.parse('${GlobalConfig.apiHost}/eps'),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final List<dynamic> data = json.decode(response.body);
        setState(() {
          _epsList = List<Map<String, dynamic>>.from(data);
          _isLoadingEps = false;
        });
      } else {
        setState(() {
          _isLoadingEps = false;
        });
        logger.d('Error al cargar EPS: ${response.statusCode}');
      }
    } catch (e) {
      setState(() {
        _isLoadingEps = false;
      });
      logger.d('Error al cargar EPS: $e');
    }
  }

  // Función para cargar las poblaciones vulnerables
  Future<void> _fetchPoblacionesVulnerables() async {
    setState(() {
      _isLoadingPoblacionVulnerable = true;
    });

    try {
      final response = await http.get(
        Uri.parse('${GlobalConfig.apiHost}/vulnerabilidad'),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final List<dynamic> data = json.decode(response.body);
        setState(() {
          _poblacionesVulnerables = List<Map<String, dynamic>>.from(data);
          _isLoadingPoblacionVulnerable = false;
        });
      } else {
        setState(() {
          _isLoadingPoblacionVulnerable = false;
        });
        logger.d('Error al cargar poblaciones vulnerables: ${response.statusCode}');
      }
    } catch (e) {
      setState(() {
        _isLoadingPoblacionVulnerable = false;
      });
      logger.d('Error al cargar poblaciones vulnerables: $e');
    }
  }

  // Lógica para mostrar DatePicker y guardar la fecha
  Future<void> _pickBirthDate() async {
    final now = DateTime.now();
    final initialDate = DateTime(now.year - 18, now.month, now.day);
    final newDate = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(1900),
      lastDate: now,
      helpText: 'Selecciona tu fecha de nacimiento',
      cancelText: 'Cancelar',
      confirmText: 'OK',
    );
    if (newDate == null) return;
    setState(() {
      _selectedBirthDate = newDate;
      _birthDateController.text = DateFormat('yyyy-MM-dd').format(newDate);
    });
  }

  // Lógica para mostrar DatePicker para la fecha de expedición del documento
  Future<void> _pickExpedicionDate() async {
    final now = DateTime.now();
    final newDate = await showDatePicker(
      context: context,
      initialDate: _selectedExpedicionDate ?? now,
      firstDate: DateTime(1900),
      lastDate: now,
      helpText: 'Selecciona la fecha de expedición del documento',
      cancelText: 'Cancelar',
      confirmText: 'OK',
    );
    if (newDate == null) return;
    setState(() {
      _selectedExpedicionDate = newDate;
      _fechaExpedicionDocumentoController.text = DateFormat('yyyy-MM-dd').format(newDate);
    });
  }

  

  // Función para buscar barrios
  // Future<void> _searchBarrios(String query) async {
  //   if (query.isEmpty) {
  //     setState(() {
  //       _barrioSuggestions = [];
  //       _isLoadingBarrios = false;
  //       _showBarrioSuggestions = false;
  //     });
  //     return;
  //   }

  //   setState(() {
  //     _isLoadingBarrios = true;
  //     _showBarrioSuggestions = true;
  //   });

  //   try {
  //     final response = await http.get(
  //       Uri.parse('${GlobalConfig.apiHost}/barrio/filterBarrio?texto=$query'),
  //     );

  //     if (response.statusCode == 200) {
  //       final List<dynamic> data = json.decode(response.body);
  //       setState(() {
  //         // Asumiendo que la API devuelve una lista de objetos con una propiedad 'nombre'
  //         _barrioSuggestions = data.map<String>((item) => item['nombre'] as String).toList();
  //         _isLoadingBarrios = false;
  //       });
  //     } else {
  //       setState(() {
  //         _barrioSuggestions = [];
  //         _isLoadingBarrios = false;
  //       });
  //     }
  //   } catch (e) {
  //     logger.e('Error al buscar barrios: $e');
  //     setState(() {
  //       _barrioSuggestions = [];
  //       _isLoadingBarrios = false;
  //     });
  //   }
  // }

  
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
        // Guarda la lista completa de barrios
        _barrios = List<Map<String, dynamic>>.from(data);
        // Solo guarda los nombres para mostrar en las sugerencias
        _barrioSuggestions = data.map<String>((item) => item['nombre'] as String).toList();
        _isLoadingBarrios = false;
      });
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
  // Busca el barrio en la lista completa para obtener su ID
  String? barrioId;
  for (var barrio in _barrios) {
    if (barrio['nombre'] == barrioNombre) {
      barrioId = barrio['id'];
      break;
    }
  }
  
  // Mueve los logs fuera del bucle para ver el valor final
  logger.d('Barrio seleccionado: $barrioNombre');
  logger.d('ID del barrio seleccionado: $barrioId');

  setState(() {
    _neighborhoodController.text = barrioNombre;  // Nombre del barrio
    _dataBarrioIdController.text = barrioId ?? ''; // ID del barrio (como String)
    _showBarrioSuggestions = false;
  });
}

  // Función de registro
  // Future<void> _register() async {
  //   if (!_formKey.currentState!.validate() || _selectedBirthDate == null) {
  //     return;
  //   }

  //   setState(() => _isLoading = true);

  //   try {
  //     final response = await _authService.register(
  //       email: _emailController.text.trim(),
  //       password: "", // Enviamos una cadena vacía o el backend debe manejar este caso
  //       fullName: _fullNameController.text.trim(),
  //       documentType: _documentTypeController.text.trim(),
  //       documentNumber: int.parse(_documentNumberController.text.trim()),
  //       phoneNumber: _phoneNumberController.text.trim(),
  //       birthDate: _selectedBirthDate!,
  //       gender: _genderController.text.trim(),
  //       address: _addressController.text.trim(),
  //       barrioId: _neighborhoodController.text.trim(),
  //       neighborhood: _neighborhoodController.text.trim(),
  //       commune: _communeController.text.trim(),
  //       ethnicity: _ethnicityController.text.trim(),
  //       condition: _conditionController.text.trim(),
  //       educationLevel: _educationLevelController.text.trim(),
  //       // description: _descriptionController.text.trim(),
  //       healthRegime: _healthRegimeController.text.trim(),
  //       eps: _epsController.text.trim(),
  //       bloodType: _bloodTypeController.text.trim(),
  //       emergencyContactName: _emergencyContactNameController.text.trim(),
  //       emergencyContactPhone: _emergencyContactPhoneController.text.trim(),
  //       poblacionVulnerable: _poblacionVulnerableController.text.trim(),
  //       // zona: _zonaController.text.trim(),
  //     );

  //     ScaffoldMessenger.of(context).showSnackBar(
  //       const SnackBar(
  //         content: Text('¡su usuario es la cedula y su contraselña es la cedula!'),
  //         backgroundColor: Colors.green,
  //       ),
  //     );
  //     Navigator.of(context).pop();
  //   } catch (e) {
  //     ScaffoldMessenger.of(context).showSnackBar(
  //       SnackBar(
  //         content: Text(e.toString()),
  //         backgroundColor: Colors.red,
  //       ),
  //     );
  //   } finally {
  //     setState(() => _isLoading = false);
  //   }
  // }

  Future<void> _register() async {
  if (!_formKey.currentState!.validate() || _selectedBirthDate == null || _selectedExpedicionDate == null) {
    return;
  }

  setState(() => _isLoading = true);

  try {
    final response = await _authService.register(
      email: _emailController.text.trim(),
      password: "", // Enviamos una cadena vacía o el backend debe manejar este caso
      fullName: _fullNameController.text.trim(),
      documentType: _documentTypeController.text.trim(),
      documentNumber: int.parse(_documentNumberController.text.trim()),
      phoneNumber: _phoneNumberController.text.trim(),
      birthDate: _selectedBirthDate!,
      fechaExpedicionDocumento: _selectedExpedicionDate!,
      gender: _genderController.text.trim(),
      address: _addressController.text.trim(),
      barrioId: _dataBarrioIdController.text.trim(), // Envía el ID del barrio como String
      neighborhood: _neighborhoodController.text.trim(), // Nombre del barrio
      commune: _communeController.text.trim(),
      ethnicity: _ethnicityController.text.trim(),
      condition: _conditionController.text.trim(),
      educationLevel: _educationLevelController.text.trim(),
      healthRegime: _healthRegimeController.text.trim(),
      eps: _showCustomEps ? _customEpsController.text.trim() : _epsController.text.trim(),
      bloodType: _bloodTypeController.text.trim(),
      emergencyContactName: _emergencyContactNameController.text.trim(),
      emergencyContactPhone: _emergencyContactPhoneController.text.trim(),
      poblacionVulnerable: _poblacionVulnerableController.text.trim(),
    );

    // Guardar fecha_expedicion_documento en SharedPreferences
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('fecha_expedicion_documento', _fechaExpedicionDocumentoController.text);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('¡su usuario es la cedula y su contraselña es la cedula!'),
        backgroundColor: Colors.green,
      ),
    );
    Navigator.of(context).pop();
  } catch (e) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(e.toString()),
        backgroundColor: Colors.red,
      ),
    );
  } finally {
    setState(() => _isLoading = false);
  }
}

  @override
  void dispose() {
    _emailController.dispose();
    _fullNameController.dispose();
    _documentTypeController.dispose();
    _documentNumberController.dispose();
    _phoneNumberController.dispose();
    _birthDateController.dispose();
    _genderController.dispose();
    _addressController.dispose();
    _neighborhoodController.dispose();
    _dataBarrioIdController.dispose();
    _communeController.dispose();
    _ethnicityController.dispose();
    _conditionController.dispose();
    _educationLevelController.dispose();
    // _descriptionController.dispose();
    _healthRegimeController.dispose();
    _epsController.dispose();
    _bloodTypeController.dispose();
    _emergencyContactNameController.dispose();
    _emergencyContactPhoneController.dispose();
    _poblacionVulnerableController.dispose();
    // _zonaController.dispose();
    _customEthnicityController.dispose();
    _customConditionController.dispose();
    _customEpsController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Fondo con imagen y capa semitransparente para un efecto moderno
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/img/fondo7.jpg',
              fit: BoxFit.cover,
            ),
          ),
          // Reducimos la opacidad para mayor transparencia (0.25 en vez de 0.35)
          Positioned.fill(
            child: Container(
              color: Colors.black.withOpacity(0.25),
            ),
          ),
          SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 40),
            child: Column(
              children: [
                // Título
                const Text(
                  'Crea tu Cuenta',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Completa tus datos para registrarte',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 30),
                // Tarjeta del formulario con mayor transparencia (0.85)
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.85),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.2),
                        blurRadius: 10,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      children: [
                        _buildRoundedTextField(
                            controller: _fullNameController,
                            label: "Nombre Completo",
                            icon: Icons.person),
                        const SizedBox(height: 10),
                        _buildRoundedTextField(
                            controller: _emailController,
                            label: "Email",
                            icon: Icons.email,
                            validator: _validateEmail),
                        const SizedBox(height: 10),
                        _buildDocumentTypeDropdown(),
                        const SizedBox(height: 10),
                        _buildRoundedTextField(
                            controller: _documentNumberController, 
                            label: "Número de Documento",
                            icon: Icons.credit_card,
                            inputType: TextInputType.number),
                            const SizedBox(height: 10),
                        _buildRoundedTextField(
                            controller: _phoneNumberController,
                            label: "Teléfono",
                            icon: Icons.phone,
                            inputType: TextInputType.phone),
                            const SizedBox(height: 10),
                        _buildDateField(),
                        const SizedBox(height: 10),
                        _buildExpedicionDateField(),
                        const SizedBox(height: 10),
                        _buildGenderDropdown(),
                        const SizedBox(height: 10),
                        // _buildZonaDropdown(),
                        // const SizedBox(height: 10),
                        _buildRoundedTextField(
                          controller:_addressController, 
                          label: "Dirección",
                          icon: Icons.location_on),
                        const SizedBox(height: 10),
                        // Campo de barrio con autocompletado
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
                                if (_neighborhoodController.text.isNotEmpty) {
                                  _searchBarrios(_neighborhoodController.text);
                                }
                              },
                            ),
                            if (_showBarrioSuggestions && _barrioSuggestions.isNotEmpty)
                              Container(
                                margin: const EdgeInsets.only(top: 4),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  border: Border.all(color: Colors.grey.shade300),
                                  borderRadius: BorderRadius.circular(8),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.1),
                                      blurRadius: 4,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                constraints: const BoxConstraints(maxHeight: 200),
                                child: ListView.builder(
                                  shrinkWrap: true,
                                  itemCount: _barrioSuggestions.length,
                                  itemBuilder: (context, index) {
                                    return ListTile(
                                      title: Text(_barrioSuggestions[index]),
                                      onTap: () {
                                        _selectBarrio(_barrioSuggestions[index]);
                                      },
                                    );
                                  },
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        // Dropdown de comunas
                        // _buildComunaDropdown(),
                        const SizedBox(height: 10),
                        _buildEtniaDropdown(),
                        const SizedBox(height: 10),
                        _buildDiscapacidadDropdown(),
                        const SizedBox(height: 10),
                        _buildEducacionDropdown(),
                        const SizedBox(height: 10),
                        _buildRegimenSaludDropdown(),
                        const SizedBox(height: 10),
                        _buildEpsDropdown(),
                        const SizedBox(height: 10),
                        _buildBloodTypeDropdown(),
                        const SizedBox(height: 10),
                        _buildPoblacionVulnerableDropdown(),
                        const SizedBox(height: 10),
                        _buildRoundedTextField(
                            controller: _emergencyContactNameController,
                            label: "Contacto de emergencia (Nombre)",
                            icon: Icons.person),
                        
                        const SizedBox(height: 10),
                        _buildRoundedTextField(
                            controller: _emergencyContactPhoneController,
                            label: "Contacto de emergencia (Teléfono)",
                            icon: Icons.phone,
                            inputType: TextInputType.phone),
                        
                        const SizedBox(height: 20),
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: ElevatedButton(
                            onPressed: _isLoading ? null : _register,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFF44336),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: _isLoading
                                ? const CircularProgressIndicator(
                                    color: Colors.white)
                                : const Text(
                                    'Registrarme',
                                    style: TextStyle(
                                        fontSize: 18, color: Colors.white),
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
        ],
      ),
    );
  }

  Widget _buildDateField() {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: TextFormField(
      controller: _birthDateController,
      readOnly: true,
      decoration: InputDecoration(
        labelText: 'Fecha de Nacimiento',
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12), // Bordes redondeados
        ),
        filled: true,
        fillColor: Colors.grey[200], // Fondo suave
        prefixIcon: const Icon(Icons.calendar_today, color: Colors.blue), // Icono de calendario
      ),
      onTap: _pickBirthDate,
      validator: _validateRequired,
    ),
  );
}

  Widget _buildExpedicionDateField() {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: TextFormField(
      controller: _fechaExpedicionDocumentoController,
      readOnly: true,
      decoration: InputDecoration(
        labelText: 'Fecha de Expedición del Documento',
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12), // Bordes redondeados
        ),
        filled: true,
        fillColor: Colors.grey[200], // Fondo suave
        prefixIcon: const Icon(Icons.calendar_today, color: Colors.blue), // Icono de calendario
      ),
      onTap: _pickExpedicionDate,
      validator: _validateRequired,
    ),
  );
}


  // tipo de sangre

  Widget _buildBloodTypeDropdown() {
  return DropdownButtonFormField<String>(
    value: _bloodTypeController.text.isNotEmpty ? _bloodTypeController.text : null,
    decoration: InputDecoration(
      labelText: "Grupo sanguíneo",
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12), // Bordes redondeados
      ),
      filled: true,
      fillColor: Colors.grey[200], // Color de fondo suave
      prefixIcon: const Icon(Icons.bloodtype, color: Colors.red), // Icono de sangre
    ),
    items: const [
      DropdownMenuItem(value: "O+", child: Text("O+")),
      DropdownMenuItem(value: "O-", child: Text("O-")),
      DropdownMenuItem(value: "A+", child: Text("A+")),
      DropdownMenuItem(value: "A-", child: Text("A-")),
      DropdownMenuItem(value: "B+", child: Text("B+")),
      DropdownMenuItem(value: "B-", child: Text("B-")),
      DropdownMenuItem(value: "AB+", child: Text("AB+")),
      DropdownMenuItem(value: "AB-", child: Text("AB-")),
    ],
    onChanged: (String? newValue) {
      if (newValue != null) {
        setState(() {
          _bloodTypeController.text = newValue;
        });
      }
    },
  );
}

// zona
  Widget _buildZonaDropdown() {
    return DropdownButtonFormField<String>(
      value: _zonaController.text.isNotEmpty ? _zonaController.text : null,
      decoration: InputDecoration(
        labelText: "Zona",
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12), // Bordes redondeados
        ),
        filled: true,
        fillColor: Colors.grey[200], // Color de fondo suave
        prefixIcon: const Icon(Icons.map, color: Colors.green), // Icono de mapa
      ),
      items: const [
        DropdownMenuItem(value: "urbana", child: Text("Urbana")),
        DropdownMenuItem(value: "rural", child: Text("Rural")),
      ],
      onChanged: (String? newValue) {
        if (newValue != null) {
          setState(() {
            _zonaController.text = newValue;
          });
        }
      },
    );
  }


// Widget para el Dropdown de Tipo de Documento
  Widget _buildDocumentTypeDropdown() {
    return DropdownButtonFormField<String>(
      value: _documentTypeController.text.isNotEmpty
          ? _documentTypeController.text
          : null, // Valor seleccionado
      decoration: InputDecoration(
        labelText: "Tipo de Documento",
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10), // Bordes redondeados
        ),
        filled: true,
        fillColor: Colors.grey[200], // Fondo suave para destacar el campo
        contentPadding:
            const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      ),
      icon: const Icon(Icons.arrow_drop_down,
          color: Colors.deepPurple, size: 28), // Ícono de flecha
      style: const TextStyle(
          fontSize: 16, color: Colors.black), // Estilo del texto
      dropdownColor: Colors.white, // Color del menú desplegable
      items: const [
        DropdownMenuItem(
          value: "Cedula de Ciudadania",
          child: Row(
            children: [
              Icon(Icons.credit_card, color: Colors.blue), // Icono para CC
              SizedBox(width: 10),
              Text("Cédula de Ciudadanía"),
            ],
          ),
        ),
        DropdownMenuItem(
          value: "Pasaporte",
          child: Row(
            children: [
              Icon(Icons.airplane_ticket,
                  color: Colors.orange), // Icono para Pasaporte
              SizedBox(width: 10),
              Text("Pasaporte"),
            ],
          ),
        ),
        DropdownMenuItem(
          value: "DRIVER_LICENSE",
          child: Row(
            children: [
              Icon(Icons.directions_car,
                  color: Colors.green), // Icono para Licencia
              SizedBox(width: 10),
              Text("Licencia de Conducción"),
            ],
          ),
        ),
        DropdownMenuItem(
          value: "Tarjeta de Identidad",
          child: Row(
            children: [
              Icon(Icons.badge, color: Colors.purple), // Icono para TI
              SizedBox(width: 10),
              Text("Tarjeta de Identidad"),
            ],
          ),
        ),
      ],
      onChanged: (String? newValue) {
        if (newValue != null) {
          setState(() {
            _documentTypeController.text =
                newValue; // Guardar el valor seleccionado
          });
        }
      },
    );
  }

// widget para genero
  Widget _buildGenderDropdown() {
    return DropdownButtonFormField<String>(
      value: _genderController.text.isNotEmpty
          ? _genderController.text
          : null, // Valor seleccionado
      decoration: InputDecoration(
        labelText: "Género",
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10), // Bordes redondeados
        ),
        filled: true,
        fillColor: Colors.grey[200], // Fondo suave para destacar el campo
        contentPadding:
            const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      ),
      icon: const Icon(Icons.arrow_drop_down,
          color: Colors.deepPurple, size: 28), // Ícono personalizado
      style: const TextStyle(
          fontSize: 16, color: Colors.black), // Estilo del texto
      dropdownColor: Colors.white, // Color del menú desplegable
      items: const [
        DropdownMenuItem(
          value: "Hombre",
          child: Row(
            children: [
              Icon(Icons.male, color: Colors.blue), // Icono para masculino
              SizedBox(width: 10),
              Text("Hombre"),
            ],
          ),
        ),
        DropdownMenuItem(
          value: "Mujer",
          child: Row(
            children: [
              Icon(Icons.female, color: Colors.pink), // Icono para femenino
              SizedBox(width: 10),
              Text("Mujer"),
            ],
          ),
        ),
        DropdownMenuItem(
          value: "Mujer Trans",
          child: Row(
            children: [
              Icon(Icons.female, color: Colors.pink), // Icono para mujer trans
              SizedBox(width: 10),
              Text("Mujer Trans"),
            ],
          ),
        ),
        DropdownMenuItem(
          value: "Hombre Trans",
          child: Row(
            children: [
              Icon(Icons.male, color: Colors.blue), // Icono para hombre trans
              SizedBox(width: 10),
              Text("Hombre Trans"),
            ],
          ),
        ),
        DropdownMenuItem(
          value: "No Binario",
          child: Row(
            children: [
              Icon(Icons.transgender, color: Colors.purple), // Icono para no binario
              SizedBox(width: 10),
              Text("No Binario"),
            ],
          ),
        ),
        DropdownMenuItem(
          value: "Prefiero no decirlo",
          child: Row(
            children: [
              Icon(Icons.visibility_off, color: Colors.grey), // Icono para prefiero no decirlo
              SizedBox(width: 10),
              Text("Prefiero no decirlo"),
            ],
          ),
        ),
      ],
      onChanged: (String? newValue) {
        if (newValue != null) {
          setState(() {
            _genderController.text = newValue; // Guardar el valor seleccionado
          });
        }
      },
    );
  }

// decoracion de campos de textos
  Widget _buildRoundedTextField({
    required TextEditingController controller,
    required String label,
    TextInputType inputType = TextInputType.text,
    IconData? icon,
    bool isPassword = false,
    String? Function(String?)? validator,
    String? helperText,
    Widget? suffixIcon,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: inputType,
      obscureText: isPassword, // Mantiene la funcionalidad para otros campos si es necesario
      validator: validator ?? _validateRequired, // Usamos el validador si se pasa, o el validador por defecto
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: icon != null ? Icon(icon) : null,
        suffixIcon: suffixIcon, // Icono adicional (para mostrar/ocultar contraseña)
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12), // Bordes redondeados
        ),
        helperText: helperText,
        helperStyle: helperText != null ? const TextStyle(color: Color(0xFF010066)) : null,
        helperMaxLines: 2, // Permite que el texto de ayuda use hasta 2 líneas
      ),
    );
  }

  // Widget para el dropdown de etnias
// Widget _buildEtniaDropdown() {
//   return _isLoadingEtnias
//       ? Container(
//           height: 60,
//           decoration: BoxDecoration(
//             color: Colors.grey[200],
//             borderRadius: BorderRadius.circular(12),
//           ),
//           child: const Center(child: CircularProgressIndicator()),
//         )
//       : DropdownButtonFormField<String>(
//           value: _ethnicityController.text.isNotEmpty ? _ethnicityController.text : null,
//           decoration: InputDecoration(
//             labelText: "Etnia",
//             border: OutlineInputBorder(
//               borderRadius: BorderRadius.circular(12),
//             ),
//             filled: true,
//             fillColor: Colors.grey[200],
//             prefixIcon: const Icon(Icons.people, color: Colors.brown),
//             contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
//           ),
//           isExpanded: true,
//           icon: const Icon(Icons.arrow_drop_down, color: Colors.deepPurple),
//           dropdownColor: Colors.white,
//           menuMaxHeight: 300,
//           style: const TextStyle(color: Colors.black87, fontSize: 16),
//           items: _etnias.map((etnia) {
//             return DropdownMenuItem<String>(
//               value: etnia['nombre'] as String,
//               child: Text(
//                 etnia['nombre'] as String,
//                 overflow: TextOverflow.ellipsis,
//               ),
//             );
//           }).toList(),
//           onChanged: (String? newValue) {
//             if (newValue != null) {
//               setState(() {
//                 _ethnicityController.text = newValue;
//               });
//             }
//           },
//           validator: _validateRequired,
//         );
// }

// // Widget para el dropdown de discapacidades
// Widget _buildDiscapacidadDropdown() {
//   return _isLoadingDiscapacidades
//       ? Container(
//           height: 60,
//           decoration: BoxDecoration(
//             color: Colors.grey[200],
//             borderRadius: BorderRadius.circular(12),
//           ),
//           child: const Center(child: CircularProgressIndicator()),
//         )
//       : DropdownButtonFormField<String>(
//           value: _conditionController.text.isNotEmpty ? _conditionController.text : null,
//           decoration: InputDecoration(
//             labelText: "Condición (discapacidad)",
//             border: OutlineInputBorder(
//               borderRadius: BorderRadius.circular(12),
//             ),
//             filled: true,
//             fillColor: Colors.grey[200],
//             prefixIcon: const Icon(Icons.accessibility, color: Colors.blue),
//             contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
//           ),
//           isExpanded: true,
//           icon: const Icon(Icons.arrow_drop_down, color: Colors.deepPurple),
//           dropdownColor: Colors.white,
//           menuMaxHeight: 300,
//           style: const TextStyle(color: Colors.black87, fontSize: 16),
//           items: _discapacidades.map((discapacidad) {
//             return DropdownMenuItem<String>(
//               value: discapacidad['nombre'] as String,
//               child: Text(
//                 discapacidad['nombre'] as String,
//                 overflow: TextOverflow.ellipsis,
//               ),
//             );
//           }).toList(),
//           onChanged: (String? newValue) {
//             if (newValue != null) {
//               setState(() {
//                 _conditionController.text = newValue;
//               });
//             }
//           },
//           validator: _validateRequired,
//         );
// }

// Widget para el dropdown de niveles de educación
Widget _buildEducacionDropdown() {
  return _isLoadingEducacion
      ? Container(
          height: 60,
          decoration: BoxDecoration(
            color: Colors.grey[200],
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Center(child: CircularProgressIndicator()),
        )
      : DropdownButtonFormField<String>(
          value: _educationLevelController.text.isNotEmpty ? _educationLevelController.text : null,
          decoration: InputDecoration(
            labelText: "Nivel de educación",
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            filled: true,
            fillColor: Colors.grey[200],
            prefixIcon: const Icon(Icons.school, color: Colors.amber),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          ),
          isExpanded: true,
          icon: const Icon(Icons.arrow_drop_down, color: Colors.deepPurple),
          dropdownColor: Colors.white,
          menuMaxHeight: 300,
          style: const TextStyle(color: Colors.black87, fontSize: 16),
          items: _nivelesEducacion.map((nivel) {
            return DropdownMenuItem<String>(
              value: nivel['nombre'] as String,
              child: Text(
                nivel['nombre'] as String,
                overflow: TextOverflow.ellipsis,
              ),
            );
          }).toList(),
          onChanged: (String? newValue) {
            if (newValue != null) {
              setState(() {
                _educationLevelController.text = newValue;
              });
            }
          },
          validator: _validateRequired,
        );
}

// Widget para el dropdown de regímenes de salud
Widget _buildRegimenSaludDropdown() {
  return _isLoadingRegimenes
      ? Container(
          height: 60,
          decoration: BoxDecoration(
            color: Colors.grey[200],
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Center(child: CircularProgressIndicator()),
        )
      : DropdownButtonFormField<String>(
          value: _healthRegimeController.text.isNotEmpty ? _healthRegimeController.text : null,
          decoration: InputDecoration(
            labelText: "Régimen de salud",
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            filled: true,
            fillColor: Colors.grey[200],
            prefixIcon: const Icon(Icons.medical_services, color: Colors.red),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          ),
          isExpanded: true,
          icon: const Icon(Icons.arrow_drop_down, color: Colors.deepPurple),
          dropdownColor: Colors.white,
          menuMaxHeight: 300,
          style: const TextStyle(color: Colors.black87, fontSize: 16),
          items: _regimenesSalud.map((regimen) {
            return DropdownMenuItem<String>(
              value: regimen['nombre'] as String,
              child: Text(
                regimen['nombre'] as String,
                overflow: TextOverflow.ellipsis,
              ),
            );
          }).toList(),
          onChanged: (String? newValue) {
            if (newValue != null) {
              setState(() {
                _healthRegimeController.text = newValue;
              });
            }
          },
          validator: _validateRequired,
        );
}

// Widget para el dropdown de EPS
Widget _buildEpsDropdown() {
  return Column(
    children: [
      _isLoadingEps
          ? Container(
              height: 60,
              decoration: BoxDecoration(
                color: Colors.grey[200],
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Center(child: CircularProgressIndicator()),
            )
          : DropdownButtonFormField<String>(
              value: _epsController.text.isNotEmpty ? _epsController.text : null,
              decoration: InputDecoration(
                labelText: "EPS",
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: Colors.grey[200],
                prefixIcon: const Icon(Icons.local_hospital, color: Colors.teal),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              ),
              isExpanded: true,
              icon: const Icon(Icons.arrow_drop_down, color: Colors.deepPurple),
              dropdownColor: Colors.white,
              menuMaxHeight: 300,
              style: const TextStyle(color: Colors.black87, fontSize: 16),
              items: _epsList.map((eps) {
                return DropdownMenuItem<String>(
                  value: eps['nombre'] as String,
                  child: Text(
                    eps['nombre'] as String,
                    overflow: TextOverflow.ellipsis,
                  ),
                );
              }).toList(),
              onChanged: (String? newValue) {
                if (newValue != null) {
                  setState(() {
                    _epsController.text = newValue;
                    _showCustomEps = (newValue == "Otro Cual");
                    if (!_showCustomEps) {
                      _customEpsController.clear();
                    }
                  });
                }
              },
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Campo requerido';
                }
                if (value == "Otro Cual" && _customEpsController.text.trim().isEmpty) {
                  return 'Debe especificar el nombre de la EPS';
                }
                return null;
              },
            ),
      if (_showCustomEps)
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: _buildRoundedTextField(
            controller: _customEpsController,
            label: "Especifique el nombre de la EPS",
            icon: Icons.edit,
            validator: (value) {
              if (_showCustomEps && (value == null || value.isEmpty)) {
                return 'Debe especificar el nombre de la EPS';
              }
              return null;
            },
          ),
        ),
    ],
  );
}

// Widget para el dropdown de poblaciones vulnerables
Widget _buildPoblacionVulnerableDropdown() {
  return _isLoadingPoblacionVulnerable
      ? Container(
          height: 60,
          decoration: BoxDecoration(
            color: Colors.grey[200],
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Center(child: CircularProgressIndicator()),
        )
      : DropdownButtonFormField<String>(
          value: _poblacionVulnerableController.text.isNotEmpty ? _poblacionVulnerableController.text : null,
          decoration: InputDecoration(
            labelText: "Población vulnerable",
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            filled: true,
            fillColor: Colors.grey[200],
            prefixIcon: const Icon(Icons.warning, color: Colors.orange),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          ),
          isExpanded: true,
          icon: const Icon(Icons.arrow_drop_down, color: Colors.deepPurple),
          dropdownColor: Colors.white,
          menuMaxHeight: 300,
          style: const TextStyle(color: Colors.black87, fontSize: 16),
          items: _poblacionesVulnerables.map((poblacion) {
            return DropdownMenuItem<String>(
              value: poblacion['nombre'] as String,
              child: Text(
                poblacion['nombre'] as String,
                overflow: TextOverflow.ellipsis,
              ),
            );
          }).toList(),
          onChanged: (String? newValue) {
            if (newValue != null) {
              setState(() {
                _poblacionVulnerableController.text = newValue;
              });
            }
          },
          validator: _validateRequired,
        );
}
}

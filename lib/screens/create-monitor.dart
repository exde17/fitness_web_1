// ignore_for_file: use_build_context_synchronously

import 'dart:convert';

import 'package:fitness/utils/config.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:logger/logger.dart';
import 'package:shared_preferences/shared_preferences.dart';

// import 'package:flutter/services.dart';

class CreateMonitorScreen extends StatefulWidget {
  const CreateMonitorScreen({super.key});

  @override
  _CreateMonitorScreenState createState() => _CreateMonitorScreenState();
}

class _CreateMonitorScreenState extends State<CreateMonitorScreen> {
  // Controladores para los campos de texto
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  // Validadores
  final _formKey = GlobalKey<FormState>();

  // Opciones de roles disponibles
  final List<String> _roleOptions = ['monitor', 'medico'];
  
  // Rol seleccionado (por defecto 'monitor')
  String _selectedRole = 'monitor';

  // Logger para depuración
  final logger = Logger();

  // Estado de carga
  bool _isLoading = false;

  // Estado para controlar la visibilidad de la contraseña
  bool _passwordVisible = false;


  Future<void> _crearUsuario() async {
    if (_formKey.currentState?.validate() ?? false) {
      setState(() {
        _isLoading = true;
      });

      try {
        String email = _emailController.text;
        String password = _passwordController.text;
        
        final prefs = await SharedPreferences.getInstance();
        final token = prefs.getString('token');

        logger.d('Creando usuario con email: $email y rol: $_selectedRole');

        // Hacer la solicitud HTTP para crear el usuario
        final response = await http.post(
          Uri.parse('${GlobalConfig.apiHost}/auth/monitor'),
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          },
          
          body: json.encode({
            'email': email,
            'password': password,
            'rol': _selectedRole, // Usar 'rol' en lugar de 'role' y enviarlo como string
          }),
        );

        logger.d('Respuesta del servidor: ${response.statusCode} - ${response.body}');

        if (response.statusCode == 200 || response.statusCode == 201) {
          logger.i('Usuario creado exitosamente: ${response.body}');
          
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Usuario ${_selectedRole == 'monitor' ? 'Monitor' : 'Médico'} creado exitosamente'),
              backgroundColor: Colors.green,
            ),
          );
          
          // Limpiar los campos después de crear exitosamente
          _emailController.clear();
          _passwordController.clear();
          setState(() {
            _selectedRole = 'monitor'; // Restablecer al valor predeterminado
          });
        } else {
          logger.e('Error al crear usuario: ${response.statusCode} - ${response.body}');
          
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error: ${_parseErrorMessage(response.body)}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      } catch (e) {
        logger.e('Excepción al crear usuario: $e');
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error de conexión: $e'),
            backgroundColor: Colors.red,
          ),
        );
      } finally {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // Método para analizar y formatear el mensaje de error
  String _parseErrorMessage(String responseBody) {
    try {
      final Map<String, dynamic> errorData = json.decode(responseBody);
      if (errorData.containsKey('message')) {
        var message = errorData['message'];
        // Si el mensaje es una lista, tomar el primer elemento
        if (message is List && message.isNotEmpty) {
          return message[0].toString();
        }
        return message.toString();
      }
    } catch (e) {
      // Si no se puede parsear como JSON, devolver el cuerpo completo
      logger.e('Error al parsear mensaje de error: $e');
    }
    return responseBody;
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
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
          title: const Text('Crear Monitor-Medico', style: TextStyle(color: Colors.white, fontSize: 16)),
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
      // appBar: AppBar(
      //   title: const Text('Crear Usuario'),
      //   backgroundColor: const Color(0xFF010066),
      // ),
      body: Stack(
        children: [
          // Fondo de pantalla
          Positioned.fill(
            child: Image.asset(
              'assets/img/fondo8.jpg',
              fit: BoxFit.cover,
            ),
          ),
          
          // Contenido principal
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Card(
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Form(
                  key: _formKey,
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'Crear nuevo usuario',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF010066),
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 24),
                        
                        // Selección de rol
                        const Text(
                          'Tipo de usuario',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.grey),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12.0),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                isExpanded: true,
                                value: _selectedRole,
                                items: _roleOptions.map((String role) {
                                  return DropdownMenuItem<String>(
                                    value: role,
                                    child: Text(
                                      role == 'monitor' ? 'Monitor' : 'Médico',
                                      style: const TextStyle(fontSize: 16),
                                    ),
                                  );
                                }).toList(),
                                onChanged: (String? newValue) {
                                  if (newValue != null) {
                                    setState(() {
                                      _selectedRole = newValue;
                                    });
                                  }
                                },
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
              // Campo de email
              const Text(
                'Correo electrónico',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  labelText: 'Email',
                  prefixIcon: Icon(Icons.email),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'El correo es obligatorio';
                  }
                  if (!RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,4}$').hasMatch(value)) {
                    return 'Por favor ingrese un correo electrónico válido';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Campo de contraseña
              const Text(
                'Contraseña',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _passwordController,
                obscureText: !_passwordVisible,
                decoration: InputDecoration(
                  border: const OutlineInputBorder(),
                  labelText: 'Contraseña',
                  prefixIcon: const Icon(Icons.lock),
                  // Añadir botón para mostrar/ocultar contraseña
                  suffixIcon: IconButton(
                    icon: Icon(
                      // Cambiar el icono según el estado de visibilidad
                      _passwordVisible ? Icons.visibility_off : Icons.visibility,
                      color: Theme.of(context).primaryColorDark,
                    ),
                    onPressed: () {
                      // Alternar el estado de visibilidad
                      setState(() {
                        _passwordVisible = !_passwordVisible;
                      });
                    },
                    tooltip: _passwordVisible ? 'Ocultar contraseña' : 'Mostrar contraseña',
                  ),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'La contraseña es obligatoria';
                  }
                  if (value.length < 6) {
                    return 'La contraseña debe tener al menos 6 caracteres';
                  }
                  if (!RegExp(r'(?=.*[A-Z])(?=.*[a-z])(?=.*\d)').hasMatch(value)) {
                    return 'La contraseña debe tener al menos una letra mayúscula, una minúscula y un número';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Botón para crear el usuario
              ElevatedButton(
                onPressed: _isLoading ? null : _crearUsuario,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: const Color(0xFF010066),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  disabledBackgroundColor: Colors.grey,
                ),
                child: _isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : Text(
                        'Crear ${_selectedRole == 'monitor' ? 'Monitor' : 'Médico'}',
                        style: const TextStyle(
                          fontSize: 16, 
                          fontWeight: FontWeight.bold, 
                          color: Colors.white
                        ),
                      ),
              ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          
          // Indicador de carga
          if (_isLoading)
            Container(
              color: Colors.black.withOpacity(0.3),
              child: const Center(
                child: CircularProgressIndicator(),
              ),
            ),
        ],
      ),
    );
  }
}

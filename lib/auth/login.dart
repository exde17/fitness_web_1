// ignore_for_file: use_build_context_synchronously

import 'dart:convert';
import 'package:fitness/screens/caracterizacion.dart';
import 'package:fitness/utils/http_service.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:logger/logger.dart';
import '../utils/config.dart';

var logger = Logger();

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _showPassword = false;

  Future<void> _login() async {
    setState(() => _isLoading = true);
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    try {
      // final uri = Uri.parse('${GlobalConfig.apiHost}/auth/login');
      // final response = await http.post(
      //   uri,
      //   headers: {'Content-Type': 'application/json'},
      //   body: json.encode({'email': email, 'password': password}),
      // );

      final httpService = HttpService();
      final response = await httpService.post(
        '/auth/login', // Solo el endpoint, sin la URL base
        {
          'email': email,
          'password': password
        }, // El cuerpo como objeto (no necesitas json.encode)
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        logger.i('Login successful: ${response.body}');
        final responseBody = json.decode(response.body);
        final String token = responseBody['token'];
        final String id = responseBody['id'];
        final String name = responseBody['name'];
        final String documento = responseBody['documento'];
        final bool caracterizacion = responseBody['caracterizacion'];
        final bool parq = responseBody['parq'];
        final bool parqAprovado = responseBody['parqAprovado'];
        final List<dynamic> role = responseBody['role'];
        final String email = responseBody['email'];
        final dynamic fechaExpedicion = responseBody['fecha_expedicion_documento'];
        // logger.i("Token received: $token --- role:  $role"); // Log del token

        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('token', token);
        await prefs.setString('id', id);
        await prefs.setBool('caracterizacion', caracterizacion);
        await prefs.setString('name', name);
        await prefs.setString('documento', documento);
        await prefs.setBool('parq', parq);
        await prefs.setBool('parqAprovado', parqAprovado);
        await prefs.setString('role', json.encode(role));
        await prefs.setString('email', email);
        
        // Guardar fecha_expedicion_documento (puede ser null)
        if (fechaExpedicion != null) {
          await prefs.setString('fecha_expedicion_documento', fechaExpedicion.toString());
        } else {
          await prefs.remove('fecha_expedicion_documento');
        }

        // if (!caracterizacion) {
        //   // Navigator.pushNamed(context, '/caracterizacion');
        //   Navigator.push(
        //           context,
        //           MaterialPageRoute(
        //             builder: (context) =>
        //                 CaracterizacionScreen(userId: id),
        //           ),
        //         );
        // } else
        logger.i('parq: $parq');
        logger.i('role: $role');
        if (!parq && role.contains('user')) {
          Navigator.pushNamed(context, '/parqScreen');
        } else if (!parqAprovado && role.contains('user')) {
          Navigator.pushNamed(context, '/inicioPendiente');
        } else {
          Navigator.pushNamed(context, '/');
        }

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Login exitoso')),
        );
      } else {
        logger.e('Error: ${response.body}');
        final errorResponse = json.decode(response.body);
        final errorMessage = errorResponse['message'] ?? 'Error desconocido';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(errorMessage)),
        );
      }
    } catch (e) {
      logger.e('Error: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error de conexión: $e')),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Imagen de fondo
          Positioned.fill(
            child: Image.asset(
              'assets/img/fondo7.jpg', // Asegúrate de tener esta imagen en assets
              fit: BoxFit.cover,
            ),
          ),

          // Capa semitransparente para mejorar la legibilidad
          Positioned.fill(
            child: Container(
              color: Colors.black.withOpacity(0.3),
            ),
          ),

          // Contenido del Login
          Center(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Logo o título 🔥
                    const Text(
                      'Monteria Vive Fit',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 36,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      "¡Vamos a quemar calorías juntos!",
                      style: TextStyle(color: Colors.white70, fontSize: 18),
                    ),
                    const SizedBox(height: 40),

                    // Formulario
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.9),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.2),
                            blurRadius: 10,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          // Campo Email
                          TextField(
                            controller: _emailController,
                            decoration: const InputDecoration(
                              labelText: 'Usuario',
                              prefixIcon: Icon(Icons.person),
                              border: OutlineInputBorder(),
                            ),
                          ),
                          const SizedBox(height: 20),

                          // Campo Password
                          TextField(
                            controller: _passwordController,
                            decoration: InputDecoration(
                              labelText: 'Password',
                              prefixIcon: const Icon(Icons.lock),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _showPassword
                                      ? Icons.visibility_off
                                      : Icons.visibility,
                                  color: const Color(0xFFbc203f),
                                ),
                                onPressed: () {
                                  setState(() {
                                    _showPassword = !_showPassword;
                                  });
                                },
                              ),
                              border: const OutlineInputBorder(),
                            ),
                            obscureText: !_showPassword,
                          ),
                          const SizedBox(height: 10),

                          // Botón Olvidar contraseña
                          // Align(
                          //   alignment: Alignment.centerRight,
                          //   child: TextButton(
                          //     onPressed: () {
                          //       // Lógica para recuperar contraseña
                          //     },
                          //     child: const Text(
                          //       '¿Olvidaste tu contraseña?',
                          //       style: TextStyle(color: Colors.redAccent),
                          //     ),
                          //   ),
                          // ),
                          // const SizedBox(height: 20),

                          // Botón de inicio de sesión
                          SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: ElevatedButton(
                              onPressed: _isLoading ? null : _login,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.redAccent,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: _isLoading
                                  ? const CircularProgressIndicator(
                                      color: Colors.white)
                                  : const Text(
                                      'Iniciar Sesión',
                                      style: TextStyle(fontSize: 18),
                                    ),
                            ),
                          ),

                          // Botón para ir a registro
                          const SizedBox(height: 20),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Text("¿No tienes cuenta? "),
                              GestureDetector(
                                onTap: () {
                                  Navigator.pushNamed(context, '/register');
                                },
                                child: const Text(
                                  'Regístrate ahora',
                                  style: TextStyle(
                                    color: Colors.redAccent,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

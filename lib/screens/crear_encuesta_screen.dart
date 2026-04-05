// ignore_for_file: use_build_context_synchronously

import 'dart:convert';
import 'package:fitness/utils/customDrawer.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import '../utils/config.dart';
import '../auth/auth_service.dart';

class CrearEncuestaScreen extends StatefulWidget {
  const CrearEncuestaScreen({super.key});

  @override
  State<CrearEncuestaScreen> createState() => _CrearEncuestaScreenState();
}

class _CrearEncuestaScreenState extends State<CrearEncuestaScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nombreController = TextEditingController();
  final _descripcionController = TextEditingController();
  final _rutaEncuestaController = TextEditingController();
  
  DateTime _selectedFechaFin = DateTime.now().add(const Duration(days: 7));
  bool _isLoading = false;

  @override
  void dispose() {
    _nombreController.dispose();
    _descripcionController.dispose();
    _rutaEncuestaController.dispose();
    super.dispose();
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedFechaFin,
      firstDate: DateTime.now(),
      lastDate: DateTime(2030),
      locale: const Locale('es', 'ES'),
    );
    if (picked != null && picked != _selectedFechaFin) {
      setState(() {
        _selectedFechaFin = picked;
      });
    }
  }

  Future<void> _crearEncuesta() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      final Map<String, dynamic> payload = {
        "nombre": _nombreController.text,
        "descripcion": _descripcionController.text.isEmpty ? null : _descripcionController.text,
        "rutaEncuesta": _rutaEncuestaController.text,
        "fechaFin": DateFormat('yyyy-MM-dd').format(_selectedFechaFin),
      };

      logger.d('Payload: $payload');

      final response = await http.post(
        Uri.parse('${GlobalConfig.apiHost}/encuesta-google'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: json.encode(payload),
      );

      setState(() {
        _isLoading = false;
      });

      if (response.statusCode == 200 || response.statusCode == 201) {
        _showSuccess('Encuesta creada con éxito');
        // Limpiar el formulario
        _nombreController.clear();
        _descripcionController.clear();
        _rutaEncuestaController.clear();
        setState(() {
          _selectedFechaFin = DateTime.now().add(const Duration(days: 7));
        });
        // Navegar a la lista de encuestas
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Encuesta creada con éxito. Ve a la sección de Encuestas para verla.'),
            duration: Duration(seconds: 4),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        _showError('Error al crear encuesta: ${response.body}');
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      _showError('Error de conexión: $e');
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
            'Crear Encuesta',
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
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  elevation: 4,
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'Información de la Encuesta',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 20),
                        
                        // Nombre de la encuesta
                        TextFormField(
                          controller: _nombreController,
                          decoration: const InputDecoration(
                            labelText: 'Nombre de la Encuesta *',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.poll),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Por favor ingresa un nombre';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        
                        // Descripción (opcional)
                        TextFormField(
                          controller: _descripcionController,
                          decoration: const InputDecoration(
                            labelText: 'Descripción (opcional)',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.description),
                          ),
                          maxLines: 3,
                        ),
                        const SizedBox(height: 16),
                        
                        // URL de la encuesta
                        TextFormField(
                          controller: _rutaEncuestaController,
                          decoration: const InputDecoration(
                            labelText: 'URL de Google Forms *',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.link),
                            hintText: 'https://forms.gle/...',
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Por favor ingresa la URL de la encuesta';
                            }
                            if (!value.contains('http')) {
                              return 'Por favor ingresa una URL válida';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        
                        // Fecha fin
                        InkWell(
                          onTap: () => _selectDate(context),
                          child: InputDecorator(
                            decoration: const InputDecoration(
                              labelText: 'Fecha de finalización *',
                              border: OutlineInputBorder(),
                              prefixIcon: Icon(Icons.event_available),
                            ),
                            child: Text(
                              DateFormat('dd/MM/yyyy').format(_selectedFechaFin),
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                        
                        // Botón para crear encuesta
                        ElevatedButton.icon(
                          onPressed: _isLoading ? null : _crearEncuesta,
                          icon: const Icon(Icons.add_circle),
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
                                    Text('Creando...'),
                                  ],
                                )
                              : const Text('Crear Encuesta'),
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            backgroundColor: Colors.deepPurple,
                            foregroundColor: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          '* Campos obligatorios',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
// ignore_for_file: use_build_context_synchronously

import 'dart:convert';
import 'package:fitness/auth/auth_service.dart';
import 'package:fitness/utils/config.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class TipoActividadScreen extends StatefulWidget {
  const TipoActividadScreen({super.key});

  @override
  State<TipoActividadScreen> createState() => _TipoActividadScreenState();
}

class _TipoActividadScreenState extends State<TipoActividadScreen> {
  final TextEditingController _nombreController = TextEditingController();
  List<Map<String, dynamic>> _tiposActividad = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _fetchTiposActividad();
  }

  Future<void> _fetchTiposActividad() async {
    setState(() => _isLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      final response = await http.get(
        Uri.parse('${GlobalConfig.apiHost}/tipo-actividad'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        setState(() {
          _tiposActividad = List<Map<String, dynamic>>.from(json.decode(response.body));
        });
      } else {
        logger.e(response.body);
        _showError('Error al obtener tipos de actividad');
      }
    } catch (e) {
      logger.e(e);
      _showError('Error de conexión');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _addTipoActividad() async {
    final String nombre = _nombreController.text.trim();
    if (nombre.isEmpty) {
      _showError('El nombre es obligatorio');
      return;
    }

    setState(() => _isLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      final response = await http.post(
        Uri.parse('${GlobalConfig.apiHost}/tipo-actividad'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: json.encode({'nombre': nombre}),
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        _nombreController.clear();
        _fetchTiposActividad();
        _showMessage('Tipo de actividad creado con éxito');
      } else {
        _showError('No se pudo crear el tipo de actividad');
      }
    } catch (e) {
      _showError('Error de conexión');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _editTipoActividad(String id, String currentName) async {
    TextEditingController editController = TextEditingController(text: currentName);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Editar Tipo de Actividad'),
        content: TextField(
          controller: editController,
          decoration: const InputDecoration(
            labelText: 'Nuevo Nombre',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () async {
              String nuevoNombre = editController.text.trim();
              if (nuevoNombre.isEmpty) {
                _showError('El nombre no puede estar vacío');
                return;
              }

              setState(() => _isLoading = true);
              try {
                final prefs = await SharedPreferences.getInstance();
                final token = prefs.getString('token');

                final response = await http.patch(
                  Uri.parse('${GlobalConfig.apiHost}/tipo-actividad/$id'),
                  headers: {
                    'Authorization': 'Bearer $token',
                    'Content-Type': 'application/json',
                  },
                  body: json.encode({'nombre': nuevoNombre}),
                );

                if (response.statusCode == 200 || response.statusCode == 201) {
                  _fetchTiposActividad();
                  Navigator.pop(context);
                  _showMessage('Tipo de actividad actualizado');
                } else {
                  _showError('Error al actualizar el tipo de actividad');
                }
              } catch (e) {
                _showError('Error de conexión');
              } finally {
                setState(() => _isLoading = false);
              }
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteTipoActividad(String id) async {
    setState(() => _isLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      final response = await http.patch(
        Uri.parse('${GlobalConfig.apiHost}/tipo-actividad/estado/$id'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        _fetchTiposActividad();
        _showMessage('Tipo de actividad eliminado con éxito');
      } else {
        logger.e('Error al eliminar el tipo de actividad: ${response.body}');
        _showError('Error al eliminar el tipo de actividad');
      }
    } catch (e) {
      logger.e(e);
      _showError('Error de conexión');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.green),
    );
  }

  void _showError(String error) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(error), backgroundColor: Colors.red),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // appBar: AppBar(title: const Text('Gestión de Tipos de Actividad')),
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(37.0),
        child: AppBar(
          elevation: 0,
          backgroundColor: const Color(0xFF010066),
          iconTheme: const IconThemeData(color: Colors.white),
          title: const Text('Gestión de Tipos de Actividad', style: TextStyle(color: Colors.white, fontSize: 16)),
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
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _nombreController,
                    decoration: const InputDecoration(
                      labelText: 'Nombre del Tipo de Actividad',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: _isLoading ? null : _addTipoActividad,
              child: const Text('Crear Tipo de Actividad'),
            ),
            const SizedBox(height: 20),
            _isLoading
                ? const Center(child: CircularProgressIndicator())
                : Expanded(
                    child: ListView.builder(
                      itemCount: _tiposActividad.length,
                      itemBuilder: (context, index) {
                        final tipo = _tiposActividad[index];
                        return Card(
                          elevation: 3,
                          margin: const EdgeInsets.symmetric(vertical: 6),
                          child: ListTile(
                            title: Text(tipo['nombre']),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.edit, color: Colors.blue),
                                  onPressed: () => _editTipoActividad(tipo['id'], tipo['nombre']),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete, color: Colors.red),
                                  onPressed: () => _deleteTipoActividad(tipo['id']),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
          ],
        ),
      ),
    );
  }
}

// ignore_for_file: use_build_context_synchronously

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import '../utils/config.dart';
import '../auth/auth_service.dart';

class EstadisticasEncuestaScreen extends StatefulWidget {
  final Map<String, dynamic> encuesta;

  const EstadisticasEncuestaScreen({
    super.key,
    required this.encuesta,
  });

  @override
  State<EstadisticasEncuestaScreen> createState() => _EstadisticasEncuestaScreenState();
}

class _EstadisticasEncuestaScreenState extends State<EstadisticasEncuestaScreen> {
  List<Map<String, dynamic>> _respuestas = [];
  bool _isLoading = false;
  Map<String, int> _estadisticasPorRol = {};
  Map<String, List<Map<String, dynamic>>> _usuariosUnicos = {};

  @override
  void initState() {
    super.initState();
    _fetchRespuestas();
  }

  Future<void> _fetchRespuestas() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      final response = await http.get(
        Uri.parse('${GlobalConfig.apiHost}/historial-encuesta-google/encuesta/${widget.encuesta['id']}'),
        headers: {'Authorization': 'Bearer $token'},
      );

      setState(() {
        _isLoading = false;
      });

      if (response.statusCode == 200) {
        final List<dynamic> respuestasData = json.decode(response.body);
        setState(() {
          _respuestas = respuestasData.map((e) => Map<String, dynamic>.from(e)).toList();
        });
        
        _calcularEstadisticas();
        
        logger.d('Respuestas cargadas: ${_respuestas.length}');
      } else {
        _showError('Error al obtener respuestas: ${response.body}');
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      _showError('Error de conexión: $e');
    }
  }

  void _calcularEstadisticas() {
    _estadisticasPorRol.clear();
    _usuariosUnicos.clear();
    
    // Procesar respuestas para obtener usuarios únicos y estadísticas por rol
    for (var respuesta in _respuestas) {
      final usuario = respuesta['usuario'];
      final userId = usuario['id'];
      final roles = List<String>.from(usuario['role'] ?? ['user']);
      
      // Contar usuarios únicos (evitar duplicados del mismo usuario)
      if (!_usuariosUnicos.containsKey(userId)) {
        _usuariosUnicos[userId] = [];
        
        // Contar por rol (solo la primera vez que vemos al usuario)
        for (String rol in roles) {
          _estadisticasPorRol[rol] = (_estadisticasPorRol[rol] ?? 0) + 1;
        }
      }
      
      // Agregar esta respuesta al usuario
      _usuariosUnicos[userId]!.add(respuesta);
    }
    
    setState(() {});
  }

  String _formatearFecha(String fecha) {
    try {
      final DateTime fechaDateTime = DateTime.parse(fecha);
      return DateFormat('dd/MM/yyyy').format(fechaDateTime);
    } catch (e) {
      return fecha;
    }
  }

  String _obtenerRolesString(List<dynamic> roles) {
    return roles.map((rol) {
      switch (rol.toString()) {
        case 'superAdmin':
          return 'Super Admin';
        case 'monitor':
          return 'Monitor';
        case 'medico':
          return 'Médico';
        case 'user':
          return 'Usuario';
        default:
          return rol.toString();
      }
    }).join(', ');
  }

  Color _getColorPorRol(List<dynamic> roles) {
    if (roles.contains('superAdmin')) return Colors.purple;
    if (roles.contains('medico')) return Colors.blue;
    if (roles.contains('monitor')) return Colors.orange;
    return Colors.green;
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

  @override
  Widget build(BuildContext context) {
    final usuariosUnicos = _usuariosUnicos.length;
    final totalRespuestas = _respuestas.length;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Estadísticas de Encuesta',
          style: TextStyle(color: Colors.white, fontSize: 16),
        ),
        backgroundColor: const Color(0xFF010066),
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Información de la encuesta
                  Card(
                    elevation: 4,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.poll, color: Colors.deepPurple, size: 24),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  widget.encuesta['nombre'] ?? 'Sin nombre',
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (widget.encuesta['descripcion'] != null && 
                              widget.encuesta['descripcion'].isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Text(
                              widget.encuesta['descripcion'],
                              style: const TextStyle(
                                fontSize: 14,
                                color: Colors.grey,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ],
                          const SizedBox(height: 8),
                          Text(
                            'Finaliza: ${_formatearFecha(widget.encuesta['fechaFin'])}',
                            style: const TextStyle(fontSize: 14),
                          ),
                        ],
                      ),
                    ),
                  ),
                  
                  const SizedBox(height: 16),
                  
                  // Estadísticas generales
                  Card(
                    elevation: 4,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.analytics, color: Colors.blue, size: 24),
                              SizedBox(width: 8),
                              Text(
                                'Estadísticas Generales',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: Colors.green[50],
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: Colors.green[200]!),
                                  ),
                                  child: Column(
                                    children: [
                                      Text(
                                        '$usuariosUnicos',
                                        style: const TextStyle(
                                          fontSize: 24,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.green,
                                        ),
                                      ),
                                      const Text(
                                        'Usuarios Únicos',
                                        style: TextStyle(fontSize: 12),
                                        textAlign: TextAlign.center,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: Colors.blue[50],
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: Colors.blue[200]!),
                                  ),
                                  child: Column(
                                    children: [
                                      Text(
                                        '$totalRespuestas',
                                        style: const TextStyle(
                                          fontSize: 24,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.blue,
                                        ),
                                      ),
                                      const Text(
                                        'Total Accesos',
                                        style: TextStyle(fontSize: 12),
                                        textAlign: TextAlign.center,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  
                  const SizedBox(height: 16),
                  
                  // Estadísticas por rol
                  if (_estadisticasPorRol.isNotEmpty) ...[
                    Card(
                      elevation: 4,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              children: [
                                Icon(Icons.people, color: Colors.orange, size: 24),
                                SizedBox(width: 8),
                                Text(
                                  'Participación por Rol',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            ..._estadisticasPorRol.entries.map(
                              (entry) => Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      _obtenerRolesString([entry.key]),
                                      style: const TextStyle(fontSize: 14),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: _getColorPorRol([entry.key]),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        '${entry.value}',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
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
                    ),
                    
                    const SizedBox(height: 16),
                  ],
                  
                  // Lista de usuarios que respondieron
                  Card(
                    elevation: 4,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.list, color: Colors.deepPurple, size: 24),
                              SizedBox(width: 8),
                              Text(
                                'Usuarios que Respondieron',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          if (_usuariosUnicos.isEmpty)
                            const Center(
                              child: Text(
                                'Aún no hay respuestas',
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Colors.grey,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                            )
                          else
                            ..._usuariosUnicos.entries.map(
                              (entry) {
                                final usuario = entry.value.first['usuario'];
                                final cantidadAccesos = entry.value.length;
                                
                                return Container(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: Colors.grey[50],
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: Colors.grey[200]!),
                                  ),
                                  child: Row(
                                    children: [
                                      CircleAvatar(
                                        backgroundColor: _getColorPorRol(usuario['role']),
                                        radius: 20,
                                        child: Text(
                                          (usuario['usuario'] ?? usuario['email'] ?? 'U')[0].toUpperCase(),
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              usuario['usuario'] ?? usuario['email'] ?? 'Usuario',
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 14,
                                              ),
                                            ),
                                            Text(
                                              usuario['email'] ?? '',
                                              style: const TextStyle(
                                                fontSize: 12,
                                                color: Colors.grey,
                                              ),
                                            ),
                                            Text(
                                              _obtenerRolesString(usuario['role']),
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: _getColorPorRol(usuario['role']),
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (cantidadAccesos > 1)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: Colors.orange,
                                            borderRadius: BorderRadius.circular(10),
                                          ),
                                          child: Text(
                                            '$cantidadAccesos accesos',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                );
                              },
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
}

// ignore_for_file: use_build_context_synchronously

import 'dart:convert';
import 'package:fitness/auth/auth_service.dart';
import 'package:fitness/utils/config.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ListaMonitoresScreen extends StatefulWidget {
  const ListaMonitoresScreen({super.key});

  @override
  State<ListaMonitoresScreen> createState() => _ListaMonitoresScreenState();
}

class _ListaMonitoresScreenState extends State<ListaMonitoresScreen> {
  List<Map<String, dynamic>> _monitores = [];
  bool _isLoading = false;
  bool _hasError = false;
  String _errorMessage = '';
  
  // Controladores para los campos de búsqueda
  final TextEditingController _nombreController = TextEditingController();
  final TextEditingController _documentoController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fetchMonitores();
  }

  @override
  void dispose() {
    _nombreController.dispose();
    _documentoController.dispose();
    super.dispose();
  }

  Future<void> _fetchMonitores({String? nombre, String? documento}) async {
    setState(() {
      _isLoading = true;
      _hasError = false;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      // Construir la URL con los parámetros de búsqueda si existen
      String url = '${GlobalConfig.apiHost}/auth/monitor';
      
      if (nombre != null && nombre.isNotEmpty && documento != null && documento.isNotEmpty) {
        url += '?name=$nombre&documentNumber=$documento';
      } else if (nombre != null && nombre.isNotEmpty) {
        url += '?name=$nombre';
      } else if (documento != null && documento.isNotEmpty) {
        url += '?documentNumber=$documento';
      }

      final response = await http.get(
        Uri.parse(url),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final List<dynamic> data = json.decode(response.body);
        logger.i('Monitores obtenidos: ${data.length}');

        setState(() {
          _monitores = List<Map<String, dynamic>>.from(data);
          _isLoading = false;
        });
      } else {
        logger.e('Error al obtener monitores: ${response.statusCode} - ${response.body}');
        setState(() {
          _hasError = true;
          _errorMessage = 'Error al obtener monitores: ${response.statusCode}';
          _isLoading = false;
        });
      }
    } catch (e) {
      logger.e('Error en _fetchMonitores(): $e');
      setState(() {
        _hasError = true;
        _errorMessage = 'Error de conexión: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _changeMonitorStatus(String monitorId, bool currentStatus) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');
      logger.i('id: $monitorId');
      final response = await http.patch(
        Uri.parse('${GlobalConfig.apiHost}/auth/change-status/$monitorId'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: json.encode({'isActive': !currentStatus}),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        _showMessage(currentStatus 
          ? 'Monitor desactivado correctamente' 
          : 'Monitor activado correctamente');
        _fetchMonitores(); // Recargar la lista
      } else {
        _showError('Error al cambiar el estado del monitor');
      }
    } catch (e) {
      _showError('Error de conexión: $e');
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

  void _showMonitorDetails(Map<String, dynamic> monitor) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Detalles del Monitor', 
            style: TextStyle(color: Colors.deepPurple, fontWeight: FontWeight.bold)),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildDetailItem('ID', monitor['id'] ?? 'No disponible'),
                _buildDetailItem('Email', monitor['email'] ?? 'No disponible'),
                _buildDetailItem('Usuario', monitor['usuario'] ?? 'No disponible'),
                _buildDetailItem('Estado', monitor['isActive'] ? 'Activo' : 'Inactivo'),
                _buildDetailItem('Roles', (monitor['role'] as List?)?.join(', ') ?? 'No disponible'),
                _buildDetailItem('Creado', _formatDate(monitor['createAt'])),
                _buildDetailItem('Actualizado', _formatDate(monitor['updatedAt'])),
                
                const Divider(thickness: 1),
                const Text('Datos Generales:', 
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 8),
                
                if ((monitor['datosGenerales'] as List?)?.isNotEmpty ?? false) ...[
                  _buildGeneralData(monitor['datosGenerales'][0]),
                ] else
                  const Text('No hay datos generales disponibles', 
                    style: TextStyle(fontStyle: FontStyle.italic)),
              ],
            ),
          ),
          actions: [
            TextButton(
              child: const Text('Cerrar', style: TextStyle(color: Colors.deepPurple)),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        );
      },
    );
  }

  Widget _buildDetailItem(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$label: ', style: const TextStyle(fontWeight: FontWeight.bold)),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  Widget _buildGeneralData(Map<String, dynamic> data) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildDetailItem('Nombre', data['name'] ?? 'No disponible'),
        _buildDetailItem('Tipo de Documento', data['documentType'] ?? 'No disponible'),
        _buildDetailItem('Número de Documento', data['documentNumber'] ?? 'No disponible'),
        _buildDetailItem('Teléfono', data['phoneNumber'] ?? 'No disponible'),
        _buildDetailItem('Fecha de Nacimiento', _formatDate(data['birthDate'])),
        _buildDetailItem('Dirección', data['address'] ?? 'No disponible'),
        _buildDetailItem('Barrio', data['barrio'] ?? 'No disponible'),
        _buildDetailItem('Comuna/Corregimiento', data['comunaCorregimiento'] ?? 'No disponible'),
        _buildDetailItem('Etnia', data['etnia'] ?? 'No disponible'),
        _buildDetailItem('Discapacidad', data['discapacidad'] ?? 'No disponible'),
        _buildDetailItem('Género', data['gender'] ?? 'No disponible'),
        _buildDetailItem('Población Vulnerable', data['poblacionVulnerable'] ?? 'No disponible'),
        _buildDetailItem('Nivel Educativo', data['nivelEducativo'] ?? 'No disponible'),
        _buildDetailItem('Ocupación', data['ocupacion'] ?? 'No disponible'),
        _buildDetailItem('Régimen de Salud', data['regimenSalud'] ?? 'No disponible'),
        _buildDetailItem('EPS', data['eps'] ?? 'No disponible'),
        _buildDetailItem('Grupo Sanguíneo', data['grupoSanquineo'] ?? 'No disponible'),
        _buildDetailItem('Contacto de Emergencia', data['contactoEmergencia'] ?? 'No disponible'),
        _buildDetailItem('Teléfono de Contacto', data['telefonoContacto'] ?? 'No disponible'),
        _buildDetailItem('Zona', data['zona'] ?? 'No disponible'),
      ],
    );
  }

  String _formatDate(String? dateString) {
    if (dateString == null) return 'No disponible';
    try {
      final date = DateTime.parse(dateString);
      return '${date.day}/${date.month}/${date.year}';
    } catch (e) {
      return dateString;
    }
  }

  void _confirmDeleteMonitor(String monitorId, bool currentStatus) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(currentStatus ? 'Desactivar Monitor' : 'Activar Monitor'),
          content: Text(currentStatus 
            ? '¿Está seguro que desea desactivar este monitor?' 
            : '¿Está seguro que desea activar este monitor?'),
          actions: [
            TextButton(
              child: const Text('Cancelar', style: TextStyle(color: Colors.grey)),
              onPressed: () => Navigator.of(context).pop(),
            ),
            TextButton(
              child: Text(
                currentStatus ? 'Desactivar' : 'Activar', 
                style: TextStyle(color: currentStatus ? Colors.red : Colors.green)
              ),
              onPressed: () {
                Navigator.of(context).pop();
                _changeMonitorStatus(monitorId, currentStatus);
              },
            ),
          ],
        );
      },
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
      body: Column(
        children: [
          // Sección de filtros
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Filtrar Monitores',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.deepPurple,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _nombreController,
                        decoration: const InputDecoration(
                          labelText: 'Nombre',
                          prefixIcon: Icon(Icons.person, color: Colors.deepPurple),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.all(Radius.circular(12)),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _documentoController,
                        decoration: const InputDecoration(
                          labelText: 'Documento',
                          prefixIcon: Icon(Icons.badge, color: Colors.deepPurple),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.all(Radius.circular(12)),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    ElevatedButton.icon(
                      icon: const Icon(Icons.search, color: Colors.white),
                      label: const Text('Buscar'),
                      onPressed: () {
                        _fetchMonitores(
                          nombre: _nombreController.text.trim(),
                          documento: _documentoController.text.trim(),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.deepPurple,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    ElevatedButton.icon(
                      icon: const Icon(Icons.clear, color: Colors.white),
                      label: const Text('Limpiar'),
                      onPressed: () {
                        _nombreController.clear();
                        _documentoController.clear();
                        _fetchMonitores();
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.grey,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          
          // Divider
          const Divider(thickness: 1),
          
          // Lista de monitores
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _hasError
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.error_outline, color: Colors.red, size: 48),
                            const SizedBox(height: 16),
                            Text(_errorMessage),
                            const SizedBox(height: 16),
                            ElevatedButton(
                              onPressed: () => _fetchMonitores(),
                              child: const Text('Reintentar'),
                            ),
                          ],
                        ),
                      )
                    : _monitores.isEmpty
                        ? const Center(
                            child: Text('No se encontraron monitores'),
                          )
                        : ListView.builder(
                            itemCount: _monitores.length,
                            itemBuilder: (context, index) {
                              final monitor = _monitores[index];
                              final bool isActive = monitor['isActive'] ?? false;
                              final String nombre = (monitor['datosGenerales'] as List?)?.isNotEmpty ?? false
                                  ? monitor['datosGenerales'][0]['name'] ?? 'Sin nombre'
                                  : 'Sin nombre';
                              final String documento = (monitor['datosGenerales'] as List?)?.isNotEmpty ?? false
                                  ? monitor['datosGenerales'][0]['documentNumber'] ?? 'Sin documento'
                                  : 'Sin documento';
                              final String email = monitor['email'] ?? 'Sin email';

                              return Card(
                                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                elevation: 2,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  side: BorderSide(
                                    color: isActive ? Colors.green.shade200 : Colors.red.shade200,
                                    width: 1,
                                  ),
                                ),
                                child: ListTile(
                                  contentPadding: const EdgeInsets.all(12),
                                  leading: CircleAvatar(
                                    backgroundColor: isActive ? Colors.green.shade100 : Colors.red.shade100,
                                    child: Icon(
                                      Icons.person,
                                      color: isActive ? Colors.green : Colors.red,
                                    ),
                                  ),
                                  title: Text(
                                    nombre,
                                    style: const TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                  subtitle: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text('Documento: $documento'),
                                      Text('Email: $email'),
                                      Text(
                                        'Estado: ${isActive ? 'Activo' : 'Inactivo'}',
                                        style: TextStyle(
                                          color: isActive ? Colors.green : Colors.red,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        icon: const Icon(Icons.info_outline, color: Colors.blue),
                                        onPressed: () => _showMonitorDetails(monitor),
                                        tooltip: 'Ver detalles',
                                      ),
                                      IconButton(
                                        icon: Icon(
                                          isActive ? Icons.toggle_on : Icons.toggle_off,
                                          color: isActive ? Colors.green : Colors.red,
                                          size: 28,
                                        ),
                                        onPressed: () => _confirmDeleteMonitor(monitor['id'], isActive),
                                        tooltip: isActive ? 'Desactivar' : 'Activar',
                                      ),
                                    ],
                                  ),
                                  onTap: () => _showMonitorDetails(monitor),
                                ),
                              );
                            },
                          ),
          ),
        ],
      ),
    );
  }
}

import 'dart:convert';
import 'package:fitness/auth/auth_service.dart';
import 'package:fitness/utils/config.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class CambiarPasswordScreen extends StatefulWidget {
  const CambiarPasswordScreen({super.key});

  @override
  State<CambiarPasswordScreen> createState() => _CambiarPasswordScreenState();
}

class _CambiarPasswordScreenState extends State<CambiarPasswordScreen> {
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();
  
  List<Map<String, dynamic>> _users = [];
  Map<String, dynamic>? _selectedUser;
  bool _isLoading = false;
  bool _isChangingPassword = false;
  bool _showPassword = false;
  String? _newPassword;
  String? _userEmail;

  @override
  void initState() {
    super.initState();
    _fetchUsers();
  }

  Future<void> _fetchUsers({String? query}) async {
  setState(() => _isLoading = true);
  final prefs = await SharedPreferences.getInstance();
  final String? token = prefs.getString('token');

  try {
    String url = '${GlobalConfig.apiHost}/auth/search';

    if (query != null && query.isNotEmpty) {
      // Verificar si la consulta es un número o una cadena
      final isNumeric = double.tryParse(query) != null;
      if (isNumeric) {
        url += '?documentNumber=$query';
      } else {
        url += '?name=$query';
      }
    }

    final response = await http.get(
      Uri.parse(url),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final Map<String, dynamic> responseData = json.decode(response.body);
      
      // Ahora obtenemos la lista de usuarios desde la propiedad 'users'
      if (responseData.containsKey('users')) {
        final List<dynamic> usersData = responseData['users'];
        
        setState(() {
          _users = List<Map<String, dynamic>>.from(usersData.map((user) {
            // Asegurar que tengamos un 'nombre' para mostrar en la UI
            if (user['datosGenerales'] != null && user['datosGenerales'].isNotEmpty) {
              user['nombre'] = user['datosGenerales'][0]['name'];
              user['documentNumber'] = user['datosGenerales'][0]['documentNumber'];
            } else {
              user['nombre'] = user['email'] ?? 'Sin nombre';
            }
            return user;
          }));
          _isLoading = false;
        });
        logger.i('Usuarios cargados: $_users');
      } else {
        logger.e('La respuesta no contiene la propiedad "users"');
        _showError('Error en el formato de la respuesta');
      }
    } else {
      logger.e('Error al obtener usuarios: ${response.body}');
      _showError('Error al obtener usuarios');
    }
  } catch (e) {
    logger.e('Error al cargar usuarios: $e');
    _showError('Error de conexión: $e');
  } finally {
    setState(() => _isLoading = false);
  }
}
  // Future<void> _fetchUsers({String? query}) async {
  //   setState(() => _isLoading = true);
  //   final prefs = await SharedPreferences.getInstance();
  //   final String? token = prefs.getString('token');

  //   try {
  //     // String url = '${GlobalConfig.apiHost}/parq/aprobados';
  //     String url = '${GlobalConfig.apiHost}/auth/search';

  //     if (query != null && query.isNotEmpty) {
  //       // Verificar si la consulta es un número o una cadena
  //       final isNumeric = double.tryParse(query) != null;
  //       if (isNumeric) {
  //         url += '?documentNumber=$query';
  //       } else {
  //         url += '?name=$query';
  //       }
  //     }

  //     final response = await http.get(
  //       Uri.parse(url),
  //       headers: {'Authorization': 'Bearer $token'},
  //     );

  //     if (response.statusCode == 200 || response.statusCode == 201) {
  //       final List<dynamic> data = json.decode(response.body);
  //       setState(() {
  //         _users = List<Map<String, dynamic>>.from(data);
  //         _isLoading = false;
  //       });
  //       logger.i('Usuarios cargados: ${_users}');
  //     } else {
  //       logger.e('Error al obtener usuarios: ${response.body}');
  //       _showError('Error al obtener usuarios');
  //     }
  //   } catch (e) {
  //     logger.e('Error al cargar usuarios: $e');
  //     _showError('Error de conexión: $e');
  //   } finally {
  //     setState(() => _isLoading = false);
  //   }
  // }

  Future<void> _changePassword() async {
    if (_selectedUser == null) {
      _showError('Debe seleccionar un usuario');
      return;
    }

    final String password = _passwordController.text.trim();
    final String confirmPassword = _confirmPasswordController.text.trim();

    if (password.isEmpty) {
      _showError('La contraseña no puede estar vacía');
      return;
    }

    if (password != confirmPassword) {
      _showError('Las contraseñas no coinciden');
      return;
    }

    setState(() => _isChangingPassword = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final String? token = prefs.getString('token');
      final String userId = _selectedUser!['id'].toString();

      final response = await http.post(
        Uri.parse('${GlobalConfig.apiHost}/auth/change-password/$userId'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: json.encode({
          'newPassword': password,
        }),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        setState(() {
          _newPassword = password;
          _userEmail = _selectedUser!['email'] ?? 'No disponible';
        });
        _showMessage('Contraseña cambiada con éxito');
        _passwordController.clear();
        _confirmPasswordController.clear();
      } else {
        _showError('No se pudo cambiar la contraseña');
      }
    } catch (e) {
      _showError('Error de conexión: $e');
    } finally {
      setState(() => _isChangingPassword = false);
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
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(37.0),
        child: AppBar(
          elevation: 0,
          backgroundColor: const Color(0xFF010066),
          iconTheme: const IconThemeData(color: Colors.white),
          title: const Text('Cambiar Contraseña', style: TextStyle(color: Colors.white, fontSize: 16)),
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
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Sección de búsqueda
            Card(
              elevation: 4,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Buscar Usuario',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _searchController,
                      decoration: InputDecoration(
                        labelText: 'Buscar por nombre o documento',
                        prefixIcon: const Icon(Icons.search, color: Color(0xFFbc203f)),
                        suffixIcon: IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchController.clear();
                            _fetchUsers();
                          },
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onSubmitted: (value) => _fetchUsers(query: value),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      icon: const Icon(Icons.search, color: Colors.white),
                      label: const Text(
                        style: TextStyle(color: Colors.white),
                        'Buscar'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFbc203f),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 24),
                      ),
                      onPressed: () => _fetchUsers(query: _searchController.text),
                    ),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 20),
            
            // Sección de resultados
            Card(
              elevation: 4,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Resultados',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 16),
                    _isLoading
                        ? const Center(child: CircularProgressIndicator())
                        : _users.isEmpty
                            ? const Center(child: Text('No se encontraron usuarios'))
                            : Container(
                                decoration: BoxDecoration(
                                  border: Border.all(color: Colors.grey.shade300),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                height: 200,
                                child: ListView.builder(
                                  itemCount: _users.length,
                                  itemBuilder: (context, index) {
                                    final user = _users[index];
                                    final bool isSelected = _selectedUser == user;
                                    
                                    return ListTile(
                                      title: Text(user['nombre'] ?? 'Sin nombre'),
                                      subtitle: Text('Documento: ${user['documentNumber'] ?? 'N/A'} '),
                                      tileColor: isSelected ? Colors.purple.withOpacity(0.1) : null,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      onTap: () {
                                        setState(() {
                                          _selectedUser = user;
                                        });
                                      },
                                      trailing: isSelected
                                          ? const Icon(Icons.check_circle, color: Colors.deepPurple)
                                          : null,
                                    );
                                  },
                                ),
                              ),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 20),
            
            // Sección de cambio de contraseña
            if (_selectedUser != null)
              Card(
                elevation: 4,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Cambiar contraseña para: ${_selectedUser!['name'] ?? 'Usuario seleccionado'}',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _passwordController,
                        obscureText: !_showPassword,
                        decoration: InputDecoration(
                          labelText: 'Nueva contraseña',
                          prefixIcon: const Icon(Icons.lock, color: Color(0xFFbc203f)),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _showPassword ? Icons.visibility_off : Icons.visibility,
                              color: const Color(0xFFbc203f),
                            ),
                            onPressed: () {
                              setState(() {
                                _showPassword = !_showPassword;
                              });
                            },
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _confirmPasswordController,
                        obscureText: !_showPassword,
                        decoration: InputDecoration(
                          labelText: 'Confirmar contraseña',
                          prefixIcon: const Icon(Icons.lock_outline, color: Color(0xFFbc203f)),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _showPassword ? Icons.visibility_off : Icons.visibility,
                              color: const Color(0xFFbc203f),
                            ),
                            onPressed: () {
                              setState(() {
                                _showPassword = !_showPassword;
                              });
                            },
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          icon: const Icon(Icons.save, color: Colors.white),
                          label: const Text(
                            style: TextStyle(color: Colors.white),
                            'Cambiar Contraseña'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFbc203f),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          onPressed: _isChangingPassword ? null : _changePassword,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              
            const SizedBox(height: 20),
            
            // Sección de resultado del cambio
            if (_newPassword != null && _userEmail != null)
              Card(
                elevation: 4,
                color: Colors.green.shade50,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Contraseña cambiada con éxito',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.green),
                      ),
                      const SizedBox(height: 16),
                      Text('Usuario: $_userEmail', style: const TextStyle(fontSize: 16)),
                      const SizedBox(height: 8),
                      Text('Nueva contraseña: $_newPassword', style: const TextStyle(fontSize: 16)),
                      const SizedBox(height: 16),
                      const Text(
                        'Importante: Guarde o comparta esta información con el usuario de forma segura.',
                        style: TextStyle(fontStyle: FontStyle.italic),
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

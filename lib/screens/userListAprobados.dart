// ignore_for_file: use_build_context_synchronously

import 'package:fitness/screens/caracterizacion.dart';
import 'package:fitness/screens/respuesta_caracterizacion.dart';
import 'package:fitness/utils/config.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:logger/logger.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

var logger = Logger();

class UserListAprobadosScreen extends StatefulWidget {
  const UserListAprobadosScreen({super.key});

  @override
  State<UserListAprobadosScreen> createState() => _UserListAprobadosScreen();
}

class _UserListAprobadosScreen extends State<UserListAprobadosScreen> {
  List<Map<String, dynamic>> _users = [];
  bool _isLoading = true;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fetchUsers();
  }

  Future<void> _fetchUsers({String? query}) async {
    final prefs = await SharedPreferences.getInstance();
    final String? token = prefs.getString('token');

    try {
      String url = '${GlobalConfig.apiHost}/parq/aprobados';
      if (query != null && query.isNotEmpty) {
        // Check if the query is a number or a string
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
        final List<dynamic> data = json.decode(response.body);
        setState(() {
          _users = List<Map<String, dynamic>>.from(data);
          _isLoading = false;
        });
        logger.i('Usuarios cargados: ${response.body}');
      } else {
        logger.e('Error al obtener usuarios: ${response.body}');
        throw Exception('Error al obtener usuarios: ${response.body}');
      }
    } catch (e) {
      logger.e('Error al cargar usuarios: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al cargar usuarios: $e')),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // cambio de estado
//  Future<void> _fetchUserState(String userId) async {
//   final prefs = await SharedPreferences.getInstance();
//   final String? token = prefs.getString('token');

//   try {
//     final String url = '${GlobalConfig.apiHost}/caracterizacion/estado/$userId'; // Ensure this URL is correct

//     final response = await http.patch(
//       Uri.parse(url),
//       headers: {'Authorization': 'Bearer $token'},
//     );

//     logger.i('Response status: ${response.statusCode}');
//     logger.i('Response body: ${response.body}');

//     if (response.statusCode == 200 || response.statusCode == 201) {
//       final Map<String, dynamic> data = json.decode(response.body);
//       // Handle the fetched user state data as needed
//       logger.i('Estado del usuario cargado: ${response.body}');
//     } else {
//       logger.e('Error al obtener estado del usuario: ${response.body}');
//       throw Exception('Error al obtener estado del usuario: ${response.body}');
//     }
//   } catch (e) {
//     logger.e('Error al cargar estado del usuario: $e');
//     ScaffoldMessenger.of(context).showSnackBar(
//       SnackBar(content: Text('Error al cargar estado del usuario: $e')),
//     );
//   }
// }

Future<void> _fetchUserState(String userId) async {
  final prefs = await SharedPreferences.getInstance();
  final String? token = prefs.getString('token');

  try {
    final String url = '${GlobalConfig.apiHost}/caracterizacion/estado/$userId';

    final response = await http.patch(
      Uri.parse(url),
      headers: {'Authorization': 'Bearer $token'},
    );

    logger.i('Response status: ${response.statusCode}');
    logger.i('Response body: ${response.body}');

    if (response.statusCode == 200 || response.statusCode == 201) {
      // Check if the response is JSON
      if (response.headers['content-type']?.contains('application/json') ?? false) {
        final Map<String, dynamic> data = json.decode(response.body);
        // Handle the fetched user state data as needed
        logger.i('Estado del usuario cargado: ${response.body}');
      } else {
        // Handle non-JSON response
        logger.i('Non-JSON response: ${response.body}');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Acción realizada: ${response.body}')),
        );
      }
    } else {
      logger.e('Error al obtener estado del usuario: ${response.body}');
      throw Exception('Error al obtener estado del usuario: ${response.body}');
    }
  } catch (e) {
    logger.e('Error al cargar estado del usuario: $e');
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Error al cargar estado del usuario: $e')),
    );
  }
}

  void _showUserOptions(BuildContext context, Map<String, dynamic> user) {
    showModalBottomSheet(
      context: context,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
      ),
      builder: (context) => Wrap(
        children: [
          // ListTile(
          //   leading: const Icon(Icons.info, color: Colors.blue),
          //   title: const Text('Resultados de Evaluación'),
          //   onTap: () {
          //     Navigator.pop(context);
          //     final userId = user['id'];
          //     if (user['id'] != null && user['id'].toString().isNotEmpty) {
          //       Navigator.push(
          //         context,
          //         MaterialPageRoute(
          //           builder: (context) =>
          //               RespuestaCaracterizacionScreen(userId: userId.toString()),
          //         ),
          //       );
          //     } else {
          //       ScaffoldMessenger.of(context).showSnackBar(
          //         const SnackBar(
          //           content: Text('Error: El usuario no tiene un ID válido'),
          //           backgroundColor: Colors.red,
          //         ),
          //       );
          //     }
          //   },
          // ),
          ListTile(
            leading: const Icon(Icons.add_chart, color: Colors.green),
            title: const Text('Crear caracterizacion'),
            onTap: () {
              Navigator.pop(context);
              final userId = user['id'];
              if (user['id'] != null && user['id'].toString().isNotEmpty) {
                // _fetchUserState(userId.toString());
                // ir a crear caracterizacion
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        CaracterizacionScreen(userId: userId.toString()),
                  ),
                );
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Error: El usuario no tiene un ID válido'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            
          ),
        ],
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
          title: const Text('Usuarios Aprobados', style: TextStyle(color: Colors.white, fontSize: 16)),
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
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/img/fondo8.jpg',
              fit: BoxFit.cover,
            ),
          ),
          Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        decoration: const InputDecoration(
                          hintText: 'Buscar por nombre o documento',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.search),
                      onPressed: () {
                        _fetchUsers(query: _searchController.text);
                      },
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : _users.isEmpty
                        ? const Center(child: Text("Busca usuarios por nombre o documento"))
                        : ListView.builder(
                            padding: const EdgeInsets.all(12),
                            itemCount: _users.length,
                            itemBuilder: (context, index) {
                              final user = _users[index];
                              return Card(
                                elevation: 4,
                                margin: const EdgeInsets.only(bottom: 12),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(15),
                                ),
                                child: ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor: Colors.blue.shade200,
                                    child: const Icon(Icons.person, color: Colors.white),
                                  ),
                                  title: Text(
                                    user['nombre'],
                                    style: const TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                  subtitle: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                          "📄 ${user['documentType']} - ${user['documentNumber']}"),
                                      Text("📞 ${user['phoneNumber']}"),
                                      Text("🧑 ${user['genero']}"),
                                    ],
                                  ),
                                  trailing:
                                      const Icon(Icons.more_vert, color: Colors.blue),
                                  onTap: () => _showUserOptions(context, user),
                                ),
                              );
                            },
                          ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}


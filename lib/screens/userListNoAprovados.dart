// // ignore_for_file: use_build_context_synchronously

// import 'dart:convert';
// import 'package:fitness/auth/auth_service.dart';
// import 'package:flutter/material.dart';
// import 'package:http/http.dart' as http;
// import 'package:shared_preferences/shared_preferences.dart';
// import 'package:fitness/utils/config.dart';

// class UsuariosNoAprobadosScreen extends StatefulWidget {
//   const UsuariosNoAprobadosScreen({super.key});

//   @override
//   State<UsuariosNoAprobadosScreen> createState() => _UsuariosNoAprobadosScreenState();
// }

// class _UsuariosNoAprobadosScreenState extends State<UsuariosNoAprobadosScreen> {
//   List<Map<String, dynamic>> _usuariosNoAprobados = [];
//   bool _isLoading = true;
//   bool _hasError = false;

//   @override
//   void initState() {
//     super.initState();
//     _fetchUsuariosNoAprobados();
//   }

//   Future<void> _fetchUsuariosNoAprobados() async {
//     setState(() {
//       _isLoading = true;
//       _hasError = false;
//     });

//     try {
//       final prefs = await SharedPreferences.getInstance();
//       final token = prefs.getString('token');

//       final response = await http.get(
//         Uri.parse('${GlobalConfig.apiHost}/parq/noaprobados'),
//         headers: {'Authorization': 'Bearer $token'},
//       );

//       if (response.statusCode == 200) {
//         final List<dynamic> data = json.decode(response.body);
//         setState(() {
//           _usuariosNoAprobados = List<Map<String, dynamic>>.from(data);
//           _isLoading = false;
//         });
//       } else {
//         setState(() {
//           _hasError = true;
//           _isLoading = false;
//         });
//       }
//     } catch (e) {
//       setState(() {
//         _hasError = true;
//         _isLoading = false;
//       });
//     }
//   }

//   Future<void> _aprobarUsuario(String id) async {
//     try {
//       final prefs = await SharedPreferences.getInstance();
//       final token = prefs.getString('token');

//       final response = await http.patch(
//         Uri.parse('${GlobalConfig.apiHost}/parq/stado/$id'),
//         headers: {
//           'Authorization': 'Bearer $token',
//           'Content-Type': 'application/json',
//         },
//       );

//       if (response.statusCode == 200 || response.statusCode == 201) {
//         ScaffoldMessenger.of(context).showSnackBar(
//           const SnackBar(content: Text("Usuario aprobado con éxito")),
//         );
//         _fetchUsuariosNoAprobados(); // Refresca la lista tras aprobar
//       } else {
//         logger.e(response.body);
//         ScaffoldMessenger.of(context).showSnackBar(
//           const SnackBar(content: Text("Error al aprobar usuario")),
//         );
//       }
//     } catch (e) {
//       logger.e(e);
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(content: Text("Error de conexión")),
//       );
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(title: const Text("Usuarios No Aprobados")),
//       body: _isLoading
//           ? const Center(child: CircularProgressIndicator())
//           : _hasError
//               ? const Center(child: Text("Error al cargar los datos"))
//               : _usuariosNoAprobados.isEmpty
//                   ? const Center(child: Text("No hay usuarios pendientes de aprobación"))
//                   : ListView.builder(
//                       padding: const EdgeInsets.all(16.0),
//                       itemCount: _usuariosNoAprobados.length,
//                       itemBuilder: (context, index) {
//                         final usuario = _usuariosNoAprobados[index];

//                         return Card(
//                           margin: const EdgeInsets.only(bottom: 12),
//                           elevation: 5,
//                           shape: RoundedRectangleBorder(
//                             borderRadius: BorderRadius.circular(12),
//                           ),
//                           child: Padding(
//                             padding: const EdgeInsets.all(12.0),
//                             child: Column(
//                               crossAxisAlignment: CrossAxisAlignment.start,
//                               children: [
//                                 Text(
//                                   usuario["nombre"],
//                                   style: const TextStyle(
//                                     fontSize: 18,
//                                     fontWeight: FontWeight.bold,
//                                   ),
//                                 ),
//                                 const SizedBox(height: 5),
//                                 Row(
//                                   children: [
//                                     const Icon(Icons.perm_identity, size: 18, color: Colors.blueGrey),
//                                     const SizedBox(width: 5),
//                                     Text(
//                                       "${usuario["documentType"]}: ${usuario["documentNumber"]}",
//                                       style: const TextStyle(fontSize: 14),
//                                     ),
//                                   ],
//                                 ),
//                                 Row(
//                                   children: [
//                                     const Icon(Icons.phone, size: 18, color: Colors.blueGrey),
//                                     const SizedBox(width: 5),
//                                     Text(usuario["phoneNumber"], style: const TextStyle(fontSize: 14)),
//                                   ],
//                                 ),
//                                 Row(
//                                   children: [
//                                     const Icon(Icons.home, size: 18, color: Colors.blueGrey),
//                                     const SizedBox(width: 5),
//                                     Text("${usuario["barrio"]}, ${usuario["comunaCorregimiento"]}", style: const TextStyle(fontSize: 14)),
//                                   ],
//                                 ),
//                                 const SizedBox(height: 10),
//                                 Row(
//                                   mainAxisAlignment: MainAxisAlignment.end,
//                                   children: [
//                                     ElevatedButton.icon(
//                                       style: ElevatedButton.styleFrom(
//                                         backgroundColor: Colors.green,
//                                         foregroundColor: Colors.white,
//                                         shape: RoundedRectangleBorder(
//                                           borderRadius: BorderRadius.circular(10),
//                                         ),
//                                       ),
//                                       onPressed: () => _aprobarUsuario(usuario["id"]),
//                                       icon: const Icon(Icons.check),
//                                       label: const Text("Aprobar"),
//                                     ),
//                                   ],
//                                 ),
//                               ],
//                             ),
//                           ),
//                         );
//                       },
//                     ),
//     );
//   }
// }

// ignore_for_file: use_build_context_synchronously

import 'dart:convert';
import 'package:fitness/auth/auth_service.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fitness/utils/config.dart';

class UsuariosNoAprobadosScreen extends StatefulWidget {
  const UsuariosNoAprobadosScreen({super.key});

  @override
  State<UsuariosNoAprobadosScreen> createState() =>
      _UsuariosNoAprobadosScreenState();
}

class _UsuariosNoAprobadosScreenState extends State<UsuariosNoAprobadosScreen> {
  List<Map<String, dynamic>> _usuariosNoAprobados = [];
  bool _isLoading = true;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _fetchUsuariosNoAprobados();
  }

  Future<void> _fetchUsuariosNoAprobados() async {
    setState(() {
      _isLoading = true;
      _hasError = false;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      final response = await http.get(
        Uri.parse('${GlobalConfig.apiHost}/parq/noaprobados'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final List<dynamic> data = json.decode(response.body);
        logger.d(data);
        setState(() {
          _usuariosNoAprobados = List<Map<String, dynamic>>.from(data);
          _isLoading = false;
        });
      } else {
        setState(() {
          _hasError = true;
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _hasError = true;
        _isLoading = false;
      });
    }
  }

  void _verDetallesUsuario(Map<String, dynamic> usuario) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => DetalleUsuarioScreen(
            usuario: usuario, onAprobar: _fetchUsuariosNoAprobados),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // appBar: AppBar(title: const Text("Usuarios No Aprobados")),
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
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/img/fondo8.jpg',
              fit: BoxFit.cover,
            ),
          ),
          _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _hasError
                  ? const Center(child: Text("Error al cargar los datos"))
                  : _usuariosNoAprobados.isEmpty
                      ? const Center(
                          child:
                              Text("No hay usuarios pendientes de aprobación"))
                      : ListView.builder(
                          padding: const EdgeInsets.all(16.0),
                          itemCount: _usuariosNoAprobados.length,
                          itemBuilder: (context, index) {
                            final usuario = _usuariosNoAprobados[index];

                            return Card(
                                margin: const EdgeInsets.only(bottom: 12),
                                elevation: 5,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: InkWell(
                                  
                                  onTap: () => _verDetallesUsuario(usuario),
                                  child: Padding(
                                    padding: const EdgeInsets.all(12.0),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Icon(Icons.perm_identity,
                                                size: 18,
                                                color: Colors.blueGrey),
                                            const SizedBox(width: 5),
                                        Text(
                                          usuario["nombre"],
                                          // "Usuario",
                                          style: const TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(height: 5),
                                        // const Row(
                                        //   children: [
                                        //     Icon(Icons.perm_identity,
                                        //         size: 18,
                                        //         color: Colors.blueGrey),
                                        //     SizedBox(width: 5),
                                        //     // Text(
                                        //     //   "Identificacion: ${usuario["name"]}",
                                        //     //   style:
                                        //     //       const TextStyle(fontSize: 14),
                                        //     // ),
                                        //   ],
                                        // ),
                                        Row(
                                          children: [
                                            const Icon(Icons.phone,
                                                size: 18,
                                                color: Colors.blueGrey),
                                            const SizedBox(width: 5),
                                            Text(usuario["phoneNumber"],
                                                style: const TextStyle(
                                                    fontSize: 14)),
                                          ],
                                        ),
                                        // Row(
                                        //   children: [
                                        //     const Icon(Icons.home,
                                        //         size: 18,
                                        //         color: Colors.blueGrey),
                                        //     const SizedBox(width: 5),
                                        //     Text(
                                        //         "${usuario["barrio"]}, ${usuario["comunaCorregimiento"]}",
                                        //         style: const TextStyle(
                                        //             fontSize: 14)),
                                        //   ],
                                        // ),
                                        
                                        // address
                                        const SizedBox(height: 10),
                                        Row(
                                          children: [
                                            const Icon(Icons.home,
                                                size: 18,
                                                color: Colors.blueGrey),
                                            const SizedBox(width: 5),
                                            Text(
                                                "${usuario["address"]}",
                                                style: const TextStyle(
                                                    fontSize: 14)),
                                          ],
                                        ),

                                      ],
                                    ),
                                  ),
                                ));
                          },
                        ),
        ],
      ),
    );
  }
}

class DetalleUsuarioScreen extends StatefulWidget {
  final Map<String, dynamic> usuario;
  final VoidCallback onAprobar;

  const DetalleUsuarioScreen(
      {super.key, required this.usuario, required this.onAprobar});

  @override
  State<DetalleUsuarioScreen> createState() => _DetalleUsuarioScreenState();
}

class _DetalleUsuarioScreenState extends State<DetalleUsuarioScreen> {
  final TextEditingController _observacionController = TextEditingController();
  bool _isApproving = false;

  @override
  void dispose() {
    _observacionController.dispose();
    super.dispose();
  }

  // Función para calcular la edad a partir de la fecha de nacimiento
  String _calcularEdad(String? fechaNacimiento) {
    if (fechaNacimiento == null || fechaNacimiento.isEmpty) {
      return 'No especificada';
    }
    
    try {
      final birthDate = DateTime.parse(fechaNacimiento);
      final today = DateTime.now();
      
      int edad = today.year - birthDate.year;
      
      // Ajustar si aún no ha cumplido años este año
      if (today.month < birthDate.month || 
          (today.month == birthDate.month && today.day < birthDate.day)) {
        edad--;
      }
      
      return '$edad años';
    } catch (e) {
      return 'Fecha inválida';
    }
  }

  Future<void> _aprobarUsuario(BuildContext context) async {
    setState(() {
      _isApproving = true;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      // Preparar el body con la observación si no está vacía
      Map<String, dynamic> body = {};
      if (_observacionController.text.trim().isNotEmpty) {
        body['observacion'] = _observacionController.text.trim();
      }

      final response = await http.patch(
        Uri.parse('${GlobalConfig.apiHost}/parq/stado/${widget.usuario["id"]}'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: json.encode(body),
      );

      setState(() {
        _isApproving = false;
      });

      if (response.statusCode == 200 || response.statusCode == 201) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Usuario aprobado con éxito"),
            backgroundColor: Colors.green,
          ),
        );
        widget.onAprobar();
        Navigator.pop(context);
      } else {
        logger.e('Error al aprobar usuario: ${response.body}');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Error al aprobar usuario: ${response.body}"),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      setState(() {
        _isApproving = false;
      });
      logger.e('Error de conexión: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Error de conexión"),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _mostrarDialogoAprobacion() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.check_circle, color: Colors.green),
              SizedBox(width: 8),
              Text('Aprobar Usuario'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '¿Estás seguro de que deseas aprobar a este usuario?',
                style: TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 16),
              const Text(
                'Observación (opcional):',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _observacionController,
                decoration: const InputDecoration(
                  hintText: 'Escriba una observación si es necesario...',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.note_add),
                ),
                maxLines: 3,
                maxLength: 500,
              ),
              const SizedBox(height: 8),
              const Text(
                'La observación quedará registrada en el historial del usuario.',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              child: const Text('Cancelar'),
              onPressed: () {
                Navigator.of(context).pop();
                _observacionController.clear();
              },
            ),
            ElevatedButton(
              onPressed: _isApproving ? null : () {
                Navigator.of(context).pop();
                _aprobarUsuario(context);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
              ),
              child: _isApproving 
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Aprobar'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    List<dynamic> preguntas = widget.usuario["preguntas"] ?? [];

    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(37.0),
        child: AppBar(
          elevation: 0,
          backgroundColor: const Color(0xFF010066),
          iconTheme: const IconThemeData(color: Colors.white),
          title: const Text(
            'Detalle de Usuario',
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
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/img/fondo8.jpg',
              fit: BoxFit.cover,
            ),
          ),
          SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Card con información del usuario
                Card(
                  elevation: 4,
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Información Personal',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.deepPurple,
                          ),
                        ),
                        const SizedBox(height: 12),
                        _infoUsuario("📄 Documento",
                            "${widget.usuario["documentType"]}: ${widget.usuario["documentNumber"]}"),
                        _infoUsuario("👤 Usuario", widget.usuario["usuario"]),
                        _infoUsuario("📞 Teléfono", widget.usuario["phoneNumber"]),
                        _infoUsuario("📍 Dirección",
                            "${widget.usuario["address"]}, ${widget.usuario["barrio"]}, Comuna ${widget.usuario["comunaCorregimiento"]}"),
                        _infoUsuario("🎂 Edad", _calcularEdad(widget.usuario["birthDate"])),
                        _infoUsuario("⚧️ Género", widget.usuario["genero"]),
                        _infoUsuario("🧑‍🤝‍🧑 Etnia", widget.usuario["etnia"]),
                        _infoUsuario("♿ Discapacidad", widget.usuario["discapacidad"]),
                      ],
                    ),
                  ),
                ),
                
                const SizedBox(height: 16),
                
                // Card con respuestas PARQ
                Card(
                  elevation: 4,
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "📋 Respuestas del PARQ",
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.deepPurple,
                          ),
                        ),
                        const SizedBox(height: 12),
                        preguntas.isNotEmpty
                            ? Column(
                                children: preguntas
                                    .map<Widget>((pregunta) => _preguntaItem(pregunta))
                                    .toList(),
                              )
                            : const Center(
                                child: Padding(
                                  padding: EdgeInsets.all(20.0),
                                  child: Text(
                                    "No hay respuestas registradas",
                                    style: TextStyle(
                                      color: Colors.grey,
                                      fontSize: 16,
                                    ),
                                  ),
                                ),
                              ),
                      ],
                    ),
                  ),
                ),
                
                const SizedBox(height: 24),
                
                // Botón de aprobación
                Center(
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 4,
                      ),
                      onPressed: _isApproving ? null : _mostrarDialogoAprobacion,
                      icon: _isApproving 
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.check_circle),
                      label: Text(
                        _isApproving ? 'Aprobando...' : 'Aprobar Usuario',
                        style: const TextStyle(fontSize: 16),
                      ),
                    ),
                  ),
                ),
                
                const SizedBox(height: 16),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoUsuario(String title, String? value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value ?? 'No especificado',
              style: const TextStyle(fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }

  Widget _preguntaItem(Map<String, dynamic> pregunta) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: pregunta["respuesta"] ? Colors.red[50] : Colors.green[50],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: pregunta["respuesta"] ? Colors.red[200]! : Colors.green[200]!,
        ),
      ),
      child: Row(
        children: [
          Icon(
            pregunta["respuesta"] ? Icons.warning : Icons.check_circle,
            color: pregunta["respuesta"] ? Colors.red : Colors.green,
            size: 24,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              pregunta["pregunta"]["enunciado"],
              style: const TextStyle(fontSize: 14),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: pregunta["respuesta"] ? Colors.red : Colors.green,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              pregunta["respuesta"] ? 'SÍ' : 'NO',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

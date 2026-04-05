// // // ignore_for_file: use_build_context_synchronously

// import 'package:fitness/auth/auth_service.dart';
// import 'package:flutter/material.dart';
// import 'package:shared_preferences/shared_preferences.dart';
// import 'dart:convert';
// import 'package:url_launcher/url_launcher.dart';
// import 'package:permission_handler/permission_handler.dart';
// import 'package:dio/dio.dart';
// import 'package:path_provider/path_provider.dart';
// import 'dart:io';

// class CustomDrawer extends StatefulWidget {
//   const CustomDrawer({super.key});

//   @override
//   // ignore: library_private_types_in_public_api
//   _CustomDrawerState createState() => _CustomDrawerState();
// }

// class _CustomDrawerState extends State<CustomDrawer> {
//   List<String> _roles = [];
//   bool _isConfigExpanded = false; // Para manejar la expansión del submenú
//   String userName = '';
//   String email = '';
//   bool _isDownloading = false;
//   double _downloadProgress = 0.0;

//   @override
//   void initState() {
//     super.initState();
//     _loadUserRole();
//     _loadUserName();
//   }

//   // metodo para cargar el nombre de usuario
//   Future<void> _loadUserName() async {
//     final prefs = await SharedPreferences.getInstance();
//      userName = prefs.getString('name')??'sin nombre';
//      email = prefs.getString('email')??'sin email';

//     if (userName != '') {
//       setState(() {
//         _roles = List<String>.from(json.decode(userName));
//       });
//     }
//   }

//   Future<void> _loadUserRole() async {
//     final prefs = await SharedPreferences.getInstance();
//     final String? roleString = prefs.getString('role');

//     if (roleString != null) {
//       setState(() {
//         _roles = List<String>.from(json.decode(roleString));
//       });
//     }
//   }

//   bool _isMonitor() {
//     return _roles.contains('monitor');
//   }

//   bool _superAdmin(){
//     return _roles.contains('superAdmin');
//   }

//   // Método para solicitar permisos de almacenamiento
//   Future<void> _requestStoragePermission() async {
//     var status = await Permission.storage.status;
//     if (!status.isGranted) {
//       // Solicita el permiso si no está concedido
//       await Permission.storage.request();
//     }
//   }

//   // Método para descargar el documento
//   Future<void> _downloadDocument() async {
//     // Solicita permisos antes de proceder con la descarga
//     await _requestStoragePermission();

//     // URL del documento a descargar
//     const String documentUrl = 'https://docs.google.com/document/d/1RCAVYidtGsjk2Fo_lNa3nztMh4kTxR1G/edit?usp=sharing&ouid=103267411217580150405&rtpof=true&sd=true';

//     // Verificar si la URL se puede abrir directamente
//     if (await canLaunchUrl(Uri.parse(documentUrl))) {
//       // Opción 1: Abrir el documento en el navegador o app de Google Docs
//       await launchUrl(Uri.parse(documentUrl), mode: LaunchMode.externalApplication);
//     } else {
//       // Opción 2: Descargar el documento (requiere permisos)
//       await _downloadFile(documentUrl);
//     }
//   }

//   // Método para descargar el archivo
//   Future<void> _downloadFile(String url) async {
//     // Verificar permiso de almacenamiento
//     var status = await Permission.storage.status;

//     if (status.isGranted) {
//       try {
//         setState(() {
//           _isDownloading = true;
//           _downloadProgress = 0.0;
//         });

//         // Modificar la URL para obtener el archivo exportado
//         // Para Google Docs, cambiamos la URL para exportar como PDF
//         final String exportUrl = url.replaceAll('/edit', '/export?format=pdf');

//         // Obtener directorio de descargas
//         final directory = await getExternalStorageDirectory();
//         final savePath = '${directory?.path}/documento_monteria_vive_fit.pdf';

//         // Configurar Dio para la descarga
//         Dio dio = Dio();
//         await dio.download(
//           exportUrl,
//           savePath,
//           onReceiveProgress: (received, total) {
//             if (total != -1) {
//               setState(() {
//                 _downloadProgress = received / total;
//               });
//             }
//           }
//         );

//         setState(() {
//           _isDownloading = false;
//         });

//         // Mostrar mensaje de éxito
//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(
//             content: Text('Documento descargado en: $savePath'),
//             backgroundColor: Colors.green,
//           ),
//         );
//       } catch (e) {
//         setState(() {
//           _isDownloading = false;
//         });

//         // Mostrar mensaje de error
//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(
//             content: Text('Error al descargar: $e'),
//             backgroundColor: Colors.red,
//           ),
//         );
//       }
//     } else {
//       // Permiso denegado
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(
//           content: Text('Se requiere permiso de almacenamiento para descargar'),
//           backgroundColor: Colors.orange,
//         ),
//       );
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Drawer(
//       child: Column(
//         children: [
//           // **Encabezado con degradado**
//           Container(
//             width: double.infinity,
//             height: 220,
//             decoration: const BoxDecoration(
//               gradient: LinearGradient(
//                 colors: [Color(0xFFbc203f), Color(0xFFbc203f)],
//                 begin: Alignment.topLeft,
//                 end: Alignment.bottomRight,
//               ),
//             ),
//             child:  SafeArea(
//               child: Padding(
//                 padding: const EdgeInsets.all(16.0),
//                 child: Row(
//                   children: [
//                     const CircleAvatar(
//                       radius: 40,
//                       // NetworkImage para cargar la imagen desde una URL
//                       backgroundImage: AssetImage(
//                         'assets/img/avatar.jpg',
//                       ),
//                     ),
//                     const SizedBox(width: 16),
//                     Expanded(
//                       child: Column(
//                         crossAxisAlignment: CrossAxisAlignment.start,
//                         mainAxisAlignment: MainAxisAlignment.center,
//                         children: [
//                           Text(
//                             userName,
//                             style: const TextStyle(
//                               color: Colors.white,
//                               fontSize: 20,
//                               fontWeight: FontWeight.bold,
//                             ),
//                           ),
//                           const SizedBox(height: 4),
//                            Text(
//                             email,
//                             style: const TextStyle(
//                               color: Colors.white70,
//                               fontSize: 14,
//                             ),
//                           ),
//                         ],
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//             ),
//           ),

//           // **Menú de opciones**
//           Expanded(
//             child: ListView(
//               padding: EdgeInsets.zero,
//               children: [
//                 _createDrawerItem(
//                   icon: Icons.home,
//                   text: 'Inicio',
//                   onTap: () {
//                     Navigator.pop(context);
//                     Navigator.pushNamed(context, '/');
//                   },
//                 ),
//                 _createDrawerItem(
//                   icon: Icons.person,
//                   text: 'Perfil',
//                   onTap: () {
//                     Navigator.pop(context);
//                     Navigator.pushNamed(context, '/perfil');
//                   },
//                 ),

//                 // Nueva opción para descargar documento
//                 _createDrawerItem(
//                   icon: Icons.file_download,
//                   text: 'Descargar Documento',
//                   onTap: _isDownloading ? null : _downloadDocument,
//                   trailing: _isDownloading
//                     ? SizedBox(
//                         width: 50,
//                         child: LinearProgressIndicator(
//                           value: _downloadProgress,
//                           backgroundColor: Colors.grey[300],
//                           valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFFbc203f)),
//                         ),
//                       )
//                     : null,
//                 ),
//                 if (!_isMonitor() && !_superAdmin())
//                   _createDrawerItem(
//                     icon: Icons.star_rate,
//                     text: 'Calificar Actividades',
//                     onTap: () {
//                       Navigator.pop(context);
//                       Navigator.pushNamed(context, '/calificar-actividades');
//                     },
//                   ),
//                 if (_isMonitor() || _superAdmin())
//                   _createDrawerItem(
//                     icon: Icons.person,
//                     text: 'Usuarios no Aprobados',
//                     onTap: () {
//                       Navigator.pop(context);
//                       Navigator.pushNamed(context, '/userListNoAprobados');
//                     },
//                   ),

//                 // 🔽 **Configuración con Submenú Mejorado**
//                 if (_isMonitor() || _superAdmin())
//                   ListTile(
//                     leading: const Icon(Icons.settings, color: Color(0xFFbc203f)),
//                     title: const Text(
//                       'Configuración',
//                       style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
//                     ),
//                     trailing: Icon(
//                       _isConfigExpanded ? Icons.expand_less : Icons.expand_more,
//                       color: const Color(0xFFbc203f),
//                     ),
//                     onTap: () {
//                       setState(() {
//                         _isConfigExpanded = !_isConfigExpanded;
//                       });
//                     },
//                   ),

//                 AnimatedContainer(
//                   duration: const Duration(milliseconds: 300),
//                   height: _isConfigExpanded ? 160 : 0, // Expande o colapsa
//                   padding: const EdgeInsets.symmetric(horizontal: 16),
//                   child: ClipRRect(
//                     borderRadius: BorderRadius.circular(12),
//                     child: Container(
//                       color: Colors.grey[200], // Color sutil de fondo
//                       child: SingleChildScrollView(
//                         child: Column(
//                           children: [
//                             Container(
//                               margin: const EdgeInsets.symmetric(
//                                   horizontal: 16, vertical: 8),
//                               padding: const EdgeInsets.all(8),
//                               decoration: BoxDecoration(
//                                 color: Colors.white,
//                                 borderRadius: BorderRadius.circular(12),
//                                 boxShadow: [
//                                   BoxShadow(
//                                     color: Colors.black.withOpacity(0.1),
//                                     blurRadius: 6,
//                                     offset: const Offset(0, 3),
//                                   ),
//                                 ],
//                               ),
//                               child: Column(
//                                 mainAxisSize: MainAxisSize
//                                     .min, // Evita que la columna crezca más de lo necesario
//                                 children: [
//                                   _createSubmenuItem(
//                                     icon: Icons.location_city,
//                                     text: 'Barrio',
//                                     onTap: () {
//                                       Navigator.pop(context);
//                                       Navigator.pushNamed(context, '/barrio');
//                                     },
//                                   ),
//                                   const Divider(),
//                                   _createSubmenuItem(
//                                     icon: Icons.park,
//                                     text: 'Parque',
//                                     onTap: () {
//                                       Navigator.pop(context);
//                                       Navigator.pushNamed(context, '/parque');
//                                     },
//                                   ),
//                                   const Divider(),
//                                   _createSubmenuItem(
//                                     icon: Icons.fitness_center,
//                                     text: 'Tipo de Actividad',
//                                     onTap: () {
//                                       Navigator.pop(context);
//                                       Navigator.pushNamed(context, '/tipo-actividad');
//                                     },
//                                   ),
//                                 ],
//                               ),
//                             ),
//                           ],
//                         ),
//                       ),

//                     ),
//                   ),
//                 ),

//                 if (_isMonitor() || _superAdmin())
//                   _createDrawerItem(
//                     icon: Icons.people_alt,
//                     text: 'Usuarios Aprobados',
//                     onTap: () {
//                       Navigator.pop(context);
//                       Navigator.pushNamed(context, '/userListAprobados');
//                     },
//                   ),
//                 if (_isMonitor() || _superAdmin())
//                   _createDrawerItem(
//                     icon: Icons.fitness_center,
//                     text: 'Actividades',
//                     onTap: () {
//                       logger.i('Roles: $_roles');
//                       Navigator.pop(context);
//                       Navigator.pushNamed(context, '/actividad');
//                     },
//                   ),

//                 if (_isMonitor() || _superAdmin())
//                   _createDrawerItem(
//                     icon: Icons.event_note,
//                     text: 'Lista Actividades',
//                     onTap: () {
//                       logger.i('Roles: $_roles');
//                       Navigator.pop(context);
//                       Navigator.pushNamed(context, '/lista-actividades');
//                     },
//                   ),

//                 // if (_isMonitor() || _superAdmin())
//                 //   _createDrawerItem(
//                 //     icon: Icons.quiz,
//                 //     text: 'Cuestionario',
//                 //     onTap: () {
//                 //       Navigator.pop(context);
//                 //       Navigator.pushNamed(context, '/parqScreen');
//                 //     },
//                 //   ),
//                 if (_isMonitor() || _superAdmin())
//                   // evwntos
//                   _createDrawerItem(
//                     icon: Icons.event,
//                     text: 'Eventos',
//                     onTap: () {
//                       Navigator.pop(context);
//                       Navigator.pushNamed(context, '/eventos');
//                     },
//                   ),

//                 //administrar eventos
//                 if (_isMonitor() || _superAdmin())
//                   _createDrawerItem(
//                     icon: Icons.event,
//                     text: 'Administrar Eventos',
//                     onTap: () {
//                       Navigator.pop(context);
//                       Navigator.pushNamed(context, '/admin-eventos');
//                     },
//                   ),

//                 //   // crear monitores
//                   if ( _superAdmin())
//                   _createDrawerItem(
//                     icon: Icons.qr_code_scanner,
//                     text: 'Crear Monitor',
//                     onTap: () {
//                       logger.i('Roles: $_roles');
//                       Navigator.pop(context);
//                       Navigator.pushNamed(context, '/create-monitor');
//                     },
//                   ),

//                 //   // genera qr
//                 //  _createDrawerItem(
//                 //     icon: Icons.event_note,
//                 //     text: 'Generar QR',
//                 //     onTap: () {
//                 //       logger.i('Roles: $_roles');
//                 //       Navigator.pop(context);
//                 //       Navigator.pushNamed(context, '/mi-qr');
//                 //     },
//                 //   ),
//               ],
//             ),
//           ),

//           const Divider(),

//           // **Cerrar sesión**
//           _createDrawerItem(
//             icon: Icons.logout,
//             text: 'Cerrar sesión',
//             onTap: () async {
//               final prefs = await SharedPreferences.getInstance();
//               await prefs.clear();
//               Navigator.pushNamedAndRemoveUntil(
//                 context,
//                 '/login',
//                 (Route<dynamic> route) => false,
//               );
//             },
//           ),
//           const SizedBox(height: 16),
//         ],
//       ),
//     );
//   }

//   /// **Crea un ítem normal del menú**
//   Widget _createDrawerItem({
//     required IconData icon,
//     required String text,
//     GestureTapCallback? onTap,
//     Widget? trailing,
//   }) {
//     return ListTile(
//       leading: Icon(icon, color: const Color(0xFF7c84aa)),
//       title: Text(
//         text,
//         style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
//       ),
//       trailing: trailing,
//       onTap: onTap,
//     );
//   }

//   /// **Crea un ítem dentro del submenú con iconos atractivos**
//   Widget _createSubmenuItem({
//     required IconData icon,
//     required String text,
//     GestureTapCallback? onTap,
//   }) {
//     return ListTile(
//       leading: Icon(icon, color: const Color(0xFF7c84aa)),
//       title: Text(
//         text,
//         style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
//       ),
//       onTap: onTap,
//     );
//   }
// }

/////////////////////////////////////////////////

// ignore_for_file: use_build_context_synchronously

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:url_launcher/url_launcher.dart';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import 'package:permission_handler/permission_handler.dart';
import '../rutes.dart';

class CustomDrawer extends StatefulWidget {
  const CustomDrawer({super.key});

  @override
  _CustomDrawerState createState() => _CustomDrawerState();
}

class _CustomDrawerState extends State<CustomDrawer> {
  List<String> _roles = [];
  bool _isConfigExpanded = false;
  String userName = '';
  String email = '';

  @override
  void initState() {
    super.initState();
    _loadUserRole();
    _loadUserName();
  }

  Future<void> _loadUserName() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      userName = prefs.getString('name') ?? 'sin nombre';
      email = prefs.getString('email') ?? 'sin email';
    });
  }

  Future<void> _loadUserRole() async {
    final prefs = await SharedPreferences.getInstance();
    final String? roleString = prefs.getString('role');

    if (roleString != null) {
      setState(() {
        _roles = List<String>.from(json.decode(roleString));
      });
    }
  }

  bool _isMonitor() {
    return _roles.contains('monitor');
  }

  bool _superAdmin() {
    return _roles.contains('superAdmin');
  }

  bool _medico() {
    return _roles.contains('medico');
  }

  // Método para abrir el documento en el navegador
  // Future<void> _openDocument() async {
  //   // URL original del documento en Google Drive
  //   final Uri documentUri = Uri.parse('https://docs.google.com/document/d/1RCAVYidtGsjk2Fo_lNa3nztMh4kTxR1G/edit?usp=sharing&ouid=103267411217580150405&rtpof=true&sd=true');
    
  //   try {
  //     // Abrir el documento en un WebView dentro de la aplicación
  //     final bool launched = await launchUrl(
  //       documentUri,
  //       mode: LaunchMode.inAppWebView,
  //       webViewConfiguration: const WebViewConfiguration(
  //         enableJavaScript: true,
  //         enableDomStorage: true,
  //       ),
  //     );
      
  //     if (!launched) {
  //       // Si no se puede abrir en WebView, intentar con el navegador externo
  //       final bool externalLaunched = await launchUrl(
  //         documentUri,
  //         mode: LaunchMode.externalApplication,
  //       );
        
  //       if (!externalLaunched) {
  //         ScaffoldMessenger.of(context).showSnackBar(
  //           const SnackBar(
  //             content: Text('No se pudo abrir el documento. Verifica tu conexión a internet.'),
  //             backgroundColor: Colors.red,
  //           ),
  //         );
  //       }
  //     }
  //   } catch (e) {
  //     ScaffoldMessenger.of(context).showSnackBar(
  //       SnackBar(
  //         content: Text('Error al abrir el documento: ${e.toString()}'),
  //         backgroundColor: Colors.red,
  //       ),
  //     );
  //   }
  // }

  Future<void> _openDocument() async {
  showDialog(
    context: context,
    builder: (BuildContext context) {
      // Obtenemos las dimensiones de la pantalla
      final size = MediaQuery.of(context).size;
      final maxHeight = size.height * 0.85; // Aumentado a 85% de la altura
      final maxWidth = size.width * 0.95; // Aumentado a 95% del ancho

      return Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 20), // Reduce el padding alrededor del diálogo
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
        child: Container(
          width: maxWidth,
          height: maxHeight,
          constraints: BoxConstraints(
            maxWidth: maxWidth,
            maxHeight: maxHeight,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.max, // Cambiado a max para usar todo el espacio
            children: [
              // Título más compacto
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8.0, horizontal: 12.0),
                child: Text(
                  'Consentimiento',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              
              // Imagen con más espacio
              Expanded(
                flex: 9, // Da más proporción a la imagen
                child: InteractiveViewer(
                  minScale: 0.5,
                  maxScale: 4.0, // Permite más zoom
                  child: Center(
                    child: Image.asset(
                      'assets/img/consentimento.jpg',
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ),
              
              // Botón más compacto
              Padding(
                padding: const EdgeInsets.only(bottom: 8.0),
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                  },
                  style: ElevatedButton.styleFrom(
                    foregroundColor: Colors.white,
                    backgroundColor: Colors.red,
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  ),
                  child: const Text('Cerrar'),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: Column(
        children: [
          // Encabezado con degradado
          Container(
            width: double.infinity,
            height: 220,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFFbc203f), Color(0xFFbc203f)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  children: [
                    const CircleAvatar(
                      radius: 40,
                      backgroundImage: AssetImage('assets/img/avatar.png'),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            userName,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            email,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Menú de opciones
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                _createDrawerItem(
                  icon: Icons.home,
                  text: 'Inicio',
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.pushNamed(context, '/');
                  },
                ),
                _createDrawerItem(
                  icon: Icons.person,
                  text: 'Perfil',
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.pushNamed(context, '/perfil');
                  },
                ),

                // Opción para ver documento
                if (!_isMonitor() && !_superAdmin() && !_medico())
                  _createDrawerItem(
                    icon: Icons.file_open,
                    text: 'Ver Documento',
                    onTap: _openDocument,
                  ),
                  
                  // Opción específica para descargar el documento
                // if (!_isMonitor() && !_superAdmin() && !_medico())  
                //   _createDrawerItem(
                //     icon: Icons.download,
                //     text: 'Descargar Documento',
                //     onTap: _downloadDocumentDirect,
                //   ),
                
                if (!_isMonitor() && !_superAdmin() && !_medico())
                  _createDrawerItem(
                    icon: Icons.star_rate,
                    text: 'Calificar Actividades',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.pushNamed(context, '/calificar-actividades');
                    },
                  ),

                if (!_isMonitor() && !_superAdmin() && !_medico())
                  _createDrawerItem(
                    icon: Icons.analytics,
                    text: 'Mis Estadísticas',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.pushNamed(context, Rutes.misEstadisticasAsistencia);
                    },
                  ),

                if (_medico())
                  _createDrawerItem(
                    icon: Icons.person,
                    text: 'Usuarios no Aprobados',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.pushNamed(context, '/userListNoAprobados');
                    },
                  ),

                // Configuración con Submenú Mejorado
                if (_superAdmin())
                  ListTile(
                    leading: const Icon(Icons.settings, color: Color(0xFFbc203f)),
                    title: const Text(
                      'Configuración',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                    ),
                    trailing: Icon(
                      _isConfigExpanded ? Icons.expand_less : Icons.expand_more,
                      color: const Color(0xFFbc203f),
                    ),
                    onTap: () {
                      setState(() {
                        _isConfigExpanded = !_isConfigExpanded;
                      });
                    },
                  ),

                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  height: _isConfigExpanded ? 160 : 0,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      color: Colors.grey[200],
                      child: SingleChildScrollView(
                        child: Column(
                          children: [
                            Container(
                              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.1),
                                    blurRadius: 6,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _createSubmenuItem(
                                    icon: Icons.location_city,
                                    text: 'Barrio',
                                    onTap: () {
                                      Navigator.pop(context);
                                      Navigator.pushNamed(context, '/barrio');
                                    },
                                  ),
                                  const Divider(),
                                  _createSubmenuItem(
                                    icon: Icons.park,
                                    text: 'Parque',
                                    onTap: () {
                                      Navigator.pop(context);
                                      Navigator.pushNamed(context, '/parque');
                                    },
                                  ),
                                  const Divider(),
                                  _createSubmenuItem(
                                    icon: Icons.fitness_center,
                                    text: 'Tipo de Actividad',
                                    onTap: () {
                                      Navigator.pop(context);
                                      Navigator.pushNamed(context, '/tipo-actividad');
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                if (_isMonitor() || _superAdmin())
                  _createDrawerItem(
                    icon: Icons.people_alt,
                    text: 'Usuarios',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.pushNamed(context, '/userListAprobados');
                    },
                  ),
                if (_superAdmin())  
                  _createDrawerItem(
                    icon: Icons.people_alt,
                    text: 'Lista Monitores',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.pushNamed(context, '/lista-monitores');
                    },
                  ),
                  
                if (_isMonitor() || _superAdmin())
                  _createDrawerItem(
                    icon: Icons.fitness_center,
                    text: 'Actividades',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.pushNamed(context, '/actividad');
                    },
                  ),

                if (_superAdmin())
                  _createDrawerItem(
                    icon: Icons.star_rate,
                    text: 'Actividades por Fechas',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.pushNamed(context, '/list-activity-super');
                    },
                  ),    

                if (_isMonitor())
                  _createDrawerItem(
                    icon: Icons.event_note,
                    text: 'Lista Actividades',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.pushNamed(context, '/lista-actividades');
                    },
                  ),

                if (_isMonitor())
                  _createDrawerItem(
                    icon: Icons.star_rate,
                    text: 'Calificaciones',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.pushNamed(context, '/calificacion-ver-monitor');
                    },
                  ),

                if (_superAdmin())
                  _createDrawerItem(
                    icon: Icons.event,
                    text: 'Eventos',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.pushNamed(context, '/eventos');
                    },
                  ),

                if ( _superAdmin())
                  _createDrawerItem(
                    icon: Icons.event,
                    text: 'Administrar Eventos',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.pushNamed(context, '/admin-eventos');
                    },
                  ),

                if (_superAdmin())
                  _createDrawerItem(
                    icon: Icons.qr_code_scanner,
                    text: 'Crear Monitor o Medico',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.pushNamed(context, '/create-monitor');
                    },
                  ),

                // cambio de contraseña
                if (_superAdmin())
                  _createDrawerItem(
                    icon: Icons.lock,
                    text: 'Cambiar Contraseña',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.pushNamed(context, '/cambiar-password-admin');
                    },
                  ),  

                // Agregar en el CustomDrawer (después de eventos)
                if (_superAdmin()) ...[
                  _createSubmenuItem(
                    icon: Icons.poll,
                    text: 'Crear Encuesta',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.pushNamed(context, '/create-encuesta');
                    },
                  ),
                ],
                ListTile(
                  leading: const Icon(Icons.assignment, color: Color.fromARGB(255, 148, 147, 147)),
                  title: const Text('Encuestas', style: TextStyle(color: Colors.black)),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.pushNamed(context, '/lista-encuestas');
                  },
                ),
              ],
            ),
          ),

          const Divider(),

          // Cerrar sesión
          _createDrawerItem(
            icon: Icons.logout,
            text: 'Cerrar sesión',
            onTap: () async {
              final prefs = await SharedPreferences.getInstance();
              await prefs.clear();
              Navigator.pushNamedAndRemoveUntil(
                context,
                '/login',
                (Route<dynamic> route) => false,
              );
            },
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _createDrawerItem({
    required IconData icon,
    required String text,
    GestureTapCallback? onTap,
    Widget? trailing,
  }) {
    return ListTile(
      leading: Icon(icon, color: const Color(0xFF7c84aa)),
      title: Text(
        text,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
      ),
      trailing: trailing,
      onTap: onTap,
    );
  }

  Widget _createSubmenuItem({
    required IconData icon,
    required String text,
    GestureTapCallback? onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: const Color(0xFF7c84aa)),
      title: Text(
        text,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
      ),
      onTap: onTap,
    );
  }
}
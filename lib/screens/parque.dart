// ignore_for_file: use_build_context_synchronously

import 'dart:async';
import 'dart:convert';
import 'package:fitness/auth/auth_service.dart';
import 'package:fitness/utils/config.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ParqueScreen extends StatefulWidget {
  const ParqueScreen({super.key});

  @override
  State<ParqueScreen> createState() => _ParqueScreenState();
}

class _ParqueScreenState extends State<ParqueScreen> {
  final TextEditingController _nombreController = TextEditingController();
  final _neighborhoodController = TextEditingController();
  // final _addressController = TextEditingController();
  List<Map<String, dynamic>> _parques = [];
  List<Map<String, dynamic>> _barrios = [];
  String? _selectedBarrioId;
  bool _isLoading = false;

  // Variables para el autocompletado de barrios
  List<String> _barrioSuggestions = [];
  bool _isLoadingBarrios = false;
  bool _showBarrioSuggestions = false;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _fetchParques();
    _fetchBarrios();
  }

   // Validaciones básicas
  String? _validateRequired(String? value) {
    if (value == null || value.isEmpty) {
      return 'Campo requerido';
    }
    return null;
  }

  Future<void> _fetchParques() async {
    setState(() => _isLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      final response = await http.get(
        Uri.parse('${GlobalConfig.apiHost}/parque'), // URL de la API de parques
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        setState(() {
          _parques = List<Map<String, dynamic>>.from(json.decode(response.body));
        });
      } else {
        _showError('Error al obtener parques');
      }
    } catch (e) {
      _showError('Error de conexión');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _fetchBarrios() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    final response = await http.get(
      Uri.parse('${GlobalConfig.apiHost}/barrio'),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      // Deserializar respuesta y extraer los barrios de la estructura anidada
      final Map<String, dynamic> responseData = json.decode(response.body);
      
      // Verificamos que exista la propiedad 'barriosPorComuna'
      if (responseData.containsKey('barriosPorComuna')) {
        final List<dynamic> barriosPorComuna = responseData['barriosPorComuna'];
        
        // Lista temporal para almacenar todos los barrios con su información de comuna
        List<Map<String, dynamic>> allBarrios = [];
        
        // Recorrer cada agrupación de comunas
        for (var group in barriosPorComuna) {
          // Obtener información de la comuna
          final Map<String, dynamic> comuna = group['comuna'];
          
          // Recorrer cada barrio en esta comuna
          if (group['barrios'] != null && group['barrios'] is List) {
            for (var barrio in group['barrios']) {
              // Crear un nuevo objeto barrio que incluya la información de la comuna
              Map<String, dynamic> enrichedBarrio = Map<String, dynamic>.from(barrio);
              // Agregar la comuna como propiedad del barrio
              enrichedBarrio['comunaCorregimiento'] = comuna;
              
              // Añadir a la lista consolidada
              allBarrios.add(enrichedBarrio);
            }
          }
        }
        
        setState(() {
          _barrios = allBarrios;
        });
        
      } else {
        logger.e('La respuesta no contiene la propiedad "barriosPorComuna"');
        _showError('Error en el formato de la respuesta');
      }
    } else {
      _showError('Error al obtener barrios');
    }
  } catch (e) {
    logger.e('Error de conexión: $e');
    _showError('Error de conexión');
  }
}

  Future<void> _addParque() async {
  final String nombre = _nombreController.text.trim();
  final String barrioNombre = _neighborhoodController.text.trim();
  
  if (nombre.isEmpty || barrioNombre.isEmpty) {
    _showError('Todos los campos son obligatorios');
    return;
  }

  // Log para depuración
  logger.i('Buscando barrio con nombre: "$barrioNombre"');
  logger.i('Lista de barrios disponibles: ${_barrios.map((b) => b['nombre']).toList()}');

  // Buscar el ID del barrio según el nombre seleccionado
  String? barrioId;
  for (var barrio in _barrios) {
    if (barrio['nombre'].toString().toLowerCase() == barrioNombre.toLowerCase()) {
      barrioId = barrio['id'];
      logger.i('¡Barrio encontrado! ID: $barrioId');
      break;
    }
  }

  if (barrioId == null) {
    logger.e('Barrio no encontrado en la lista de barrios');
    _showError('El barrio seleccionado no existe en el sistema');
    return;
  }

  // Ahora continúa con la creación del parque
  setState(() => _isLoading = true);
  try {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    final response = await http.post(
      Uri.parse('${GlobalConfig.apiHost}/parque'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: json.encode({
        'nombre': nombre, 
        'barrio': barrioId  // Ahora enviamos el ID, no el nombre
      }),
    );

    if (response.statusCode == 201 || response.statusCode == 200) {
      _nombreController.clear();
      _neighborhoodController.clear();
      _fetchParques();
      _showMessage('Parque creado con éxito');
    } else {
      logger.e('Error al crear parque: ${response.body}');
      _showError('No se pudo crear el parque');
    }
  } catch (e) {
    logger.e('Error de conexión: $e');
    _showError('Error de conexión');
  } finally {
    setState(() => _isLoading = false);
  }
}

  Future<void> _editParque(String id, String currentName, String currentBarrioId) async {
    TextEditingController editController = TextEditingController(text: currentName);
    TextEditingController barrioController = TextEditingController();
    String? selectedBarrioId = currentBarrioId;
    
    // Buscar el nombre del barrio actual
    for (var barrio in _barrios) {
      if (barrio['id'] == currentBarrioId) {
        barrioController.text = barrio['nombre'];
        break;
      }
    }

    // Variables locales para sugerencias
    List<String> barrioSuggestions = [];
    bool isLoadingBarrios = false;
    bool showBarrioSuggestions = false;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) {
          
          // Función para buscar barrios dentro del diálogo
          Future<void> searchBarriosInDialog(String query) async {
            if (query.isEmpty) {
              setModalState(() {
                barrioSuggestions = [];
                showBarrioSuggestions = false;
                isLoadingBarrios = false;
              });
              return;
            }

            setModalState(() {
              isLoadingBarrios = true;
              showBarrioSuggestions = true;
            });

            try {
              final prefs = await SharedPreferences.getInstance();
              final token = prefs.getString('token');
              
              final response = await http.get(
                Uri.parse('${GlobalConfig.apiHost}/barrio/filterBarrio?texto=$query'),
                headers: {'Authorization': 'Bearer $token'},
              );

              if (response.statusCode == 200) {
                final List<dynamic> data = json.decode(response.body);
                setModalState(() {
                  barrioSuggestions = data.map<String>((item) => item['nombre'] as String).toList();
                  isLoadingBarrios = false;
                });
              } else {
                setModalState(() {
                  barrioSuggestions = [];
                  isLoadingBarrios = false;
                });
              }
            } catch (e) {
              logger.e('Error al buscar barrios: $e');
              setModalState(() {
                barrioSuggestions = [];
                isLoadingBarrios = false;
              });
            }
          }

          return AlertDialog(
            title: const Text('Editar Parque'),
            content: Container(
              width: double.maxFinite,
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.7,
                maxWidth: MediaQuery.of(context).size.width * 0.9,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Campo para editar el nombre del parque
                  TextField(
                    controller: editController,
                    decoration: const InputDecoration(
                      labelText: 'Nuevo Nombre',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  // Campo de barrio con autocompletado
                  TextField(
                    controller: barrioController,
                    decoration: InputDecoration(
                      labelText: 'Barrio - Vereda',
                      border: OutlineInputBorder(),
                      prefixIcon: const Icon(Icons.location_city),
                      suffixIcon: isLoadingBarrios ? 
                        const SizedBox(
                          width: 20, height: 20,
                          child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
                        ) : null,
                    ),
                    onChanged: (value) {
                      // Usar un debounce simple
                      Future.delayed(const Duration(milliseconds: 300), () {
                        if (barrioController.text == value) {
                          searchBarriosInDialog(value);
                        }
                      });
                    },
                  ),
                  
                  // Lista de sugerencias
                  if (showBarrioSuggestions && barrioSuggestions.isNotEmpty)
                    Flexible(
                      child: Container(
                        margin: const EdgeInsets.only(top: 8),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey.shade300),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        height: 150,  // Altura fija para evitar problemas de layout
                        child: ListView.builder(
                          shrinkWrap: true,
                          itemCount: barrioSuggestions.length,
                          itemBuilder: (context, index) {
                            return ListTile(
                              title: Text(barrioSuggestions[index]),
                              dense: true,  // Más compacto
                              visualDensity: VisualDensity.compact,  // Más compacto
                              onTap: () {
                                // Buscar el ID del barrio seleccionado
                                for (var barrio in _barrios) {
                                  if (barrio['nombre'] == barrioSuggestions[index]) {
                                    selectedBarrioId = barrio['id'];
                                    break;
                                  }
                                }
                                
                                setModalState(() {
                                  barrioController.text = barrioSuggestions[index];
                                  showBarrioSuggestions = false;
                                });
                              },
                            );
                          },
                        ),
                      ),
                    ),
                ],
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
                  if (nuevoNombre.isEmpty || selectedBarrioId == null) {
                    _showError('Todos los campos son obligatorios');
                    return;
                  }

                  try {
                    setState(() => _isLoading = true);
                    final prefs = await SharedPreferences.getInstance();
                    final token = prefs.getString('token');

                    final response = await http.patch(
                      Uri.parse('${GlobalConfig.apiHost}/parque/$id'),
                      headers: {
                        'Authorization': 'Bearer $token',
                        'Content-Type': 'application/json',
                      },
                      body: json.encode({'nombre': nuevoNombre, 'barrio': selectedBarrioId}),
                    );

                    Navigator.pop(context);
                    
                    if (response.statusCode == 200 || response.statusCode == 201) {
                      _fetchParques();
                      _showMessage('Parque actualizado con éxito');
                    } else {
                      _showError('Error al actualizar parque');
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
          );
        },
      ),
    );
  }

Future<void> _deleteParque(String id) async {
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Eliminar Parque'),
      content: const Text('¿Estás seguro de que quieres eliminar este parque?'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: ()async {
            setState(() => _isLoading = true);
            try {
              final prefs = await SharedPreferences.getInstance();
              final token = prefs.getString('token');

              final response = await http.patch( // ← Corrección: Usamos DELETE en lugar de PATCH
                Uri.parse('${GlobalConfig.apiHost}/parque/estado/$id'), // ← Corrección: Añadimos `/`
                headers: {'Authorization': 'Bearer $token'},
              );

              if (response.statusCode == 200 || response.statusCode == 201) {
                _fetchParques();
                // ignore: use_build_context_synchronously
                Navigator.pop(context);
                _showMessage('Parque eliminado con éxito');
              } else {
                logger.e('Error al eliminar parque: ${response.body}');
                _showError('Error al eliminar parque');
              }
            } catch (e) {
              logger.e('Error de conexión: $e');
              _showError('Error de conexión');
            } finally {
              setState(() => _isLoading = false);
            }
          },
          style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
          child: const Text('Eliminar'),
        ),
      ],
    ),
  );
}

   // Función para buscar barrios
  Future<void> _searchBarrios(String query) async {
    if (query.isEmpty) {
      setState(() {
        _barrioSuggestions = [];
        _isLoadingBarrios = false;
        _showBarrioSuggestions = false;
      });
      return;
    }

    setState(() {
      _isLoadingBarrios = true;
      _showBarrioSuggestions = true;
    });

    try {
      final response = await http.get(
        Uri.parse('${GlobalConfig.apiHost}/barrio/filterBarrio?texto=$query'),
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        setState(() {
          // Asumiendo que la API devuelve una lista de objetos con una propiedad 'nombre'
          _barrioSuggestions = data.map<String>((item) => item['nombre'] as String).toList();
          _isLoadingBarrios = false;
        });
      } else {
        setState(() {
          _barrioSuggestions = [];
          _isLoadingBarrios = false;
        });
      }
    } catch (e) {
      logger.e('Error al buscar barrios: $e');
      setState(() {
        _barrioSuggestions = [];
        _isLoadingBarrios = false;
      });
    }
  }

   // Función para manejar cambios en el campo de barrio
  void _onBarrioChanged(String value) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      _searchBarrios(value);
    });
  }

  // Función para seleccionar un barrio de la lista
  // Función para seleccionar un barrio de la lista
void _selectBarrio(String barrioNombre) {
  setState(() {
    _neighborhoodController.text = barrioNombre;
    // Buscar el ID del barrio seleccionado
    for (var barrio in _barrios) {
      if (barrio['nombre'] == barrioNombre) {
        _selectedBarrioId = barrio['id'];
        logger.i('Barrio seleccionado: $barrioNombre con ID: $_selectedBarrioId');
        break;
      }
    }
    _showBarrioSuggestions = false;
  });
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
      // appBar: AppBar(title: const Text('Gestión de Parques')),
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(37.0),
        child: AppBar(
          elevation: 0,
          backgroundColor: const Color(0xFF010066),
          iconTheme: const IconThemeData(color: Colors.white),
          title: const Text('Gestión de Parques', style: TextStyle(color: Colors.white, fontSize: 16)),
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
                      labelText: 'Nombre del Parque',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // DropdownButtonFormField<String>(
            //   decoration: const InputDecoration(
            //     labelText: 'Seleccione un Barrio',
            //     border: OutlineInputBorder(),
            //   ),
            //   value: _selectedBarrioId,
            //   items: _barrios
            //       .map((barrio) => DropdownMenuItem(
            //             value: barrio['id'].toString(),
            //             child: Text(barrio['nombre']),
            //           ))
            //       .toList(),
            //   onChanged: (value) {
            //     setState(() {
            //       _selectedBarrioId = value;
            //     });
            //   },
            // ),
            // Campo de barrio con autocompletado
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            TextFormField(
                              controller: _neighborhoodController,
                              decoration: InputDecoration(
                                labelText: 'Barrio - Vereda',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                prefixIcon: const Icon(Icons.location_city),
                                suffixIcon: _isLoadingBarrios
                                    ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: Center(
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        ),
                                      )
                                    : null,
                              ),
                              onChanged: _onBarrioChanged,
                              validator: _validateRequired,
                              onTap: () {
                                if (_neighborhoodController.text.isNotEmpty) {
                                  _searchBarrios(_neighborhoodController.text);
                                }
                              },
                            ),
                            if (_showBarrioSuggestions && _barrioSuggestions.isNotEmpty)
                              Container(
                                margin: const EdgeInsets.only(top: 4),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  border: Border.all(color: Colors.grey.shade300),
                                  borderRadius: BorderRadius.circular(8),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.1),
                                      blurRadius: 4,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                constraints: const BoxConstraints(maxHeight: 200),
                                child: ListView.builder(
                                  shrinkWrap: true,
                                  itemCount: _barrioSuggestions.length,
                                  itemBuilder: (context, index) {
                                    return ListTile(
                                      title: Text(_barrioSuggestions[index]),
                                      onTap: () {
                                        _selectBarrio(_barrioSuggestions[index]);
                                      },
                                    );
                                  },
                                ),
                              ),
                          ],
                        ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: _isLoading ? null : _addParque,
              child: const Text('Crear Parque'),
            ),
            const SizedBox(height: 20),
            _isLoading
                ? const Center(child: CircularProgressIndicator())
                : Expanded(
                    child: ListView.builder(
                      itemCount: _parques.length,
                      itemBuilder: (context, index) {
                        final parque = _parques[index];
                        return Card(
                          elevation: 3,
                          margin: const EdgeInsets.symmetric(vertical: 6),
                          child: ListTile(
                            title: Text(parque['nombre']),
                            subtitle: Text('Barrio: ${parque['barrio']['nombre']}'),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.edit, color: Colors.blue),
                                  onPressed: () => _editParque(
                                      parque['id'], parque['nombre'], parque['barrio']['id']),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete, color: Colors.red),
                                  onPressed: () => _deleteParque(parque['id']),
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

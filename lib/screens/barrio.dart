import 'dart:convert';
import 'package:fitness/auth/auth_service.dart';
import 'package:fitness/utils/config.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class BarrioScreen extends StatefulWidget {
  const BarrioScreen({super.key});

  @override
  State<BarrioScreen> createState() => _BarrioScreenState();
}

class _BarrioScreenState extends State<BarrioScreen> {
  final TextEditingController _nombreController = TextEditingController();
  List<Map<String, dynamic>> _barrios = [];
  bool _isLoading = false;
  String _searchQuery = ""; // Para almacenar la búsqueda actual

  // Para almacenar la comuna seleccionada
  Map<String, dynamic>? _selectedComuna;

  @override
  void initState() {
    super.initState();
    _fetchBarrios();
  }

  // Método para buscar comunas según el texto ingresado
  Future<List<Map<String, dynamic>>> _searchComunas(String filter) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      final response = await http.get(
        Uri.parse('${GlobalConfig.apiHost}/comuna-corregimiento/search?nombre=$filter'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final Map<String, dynamic> responseData = json.decode(response.body);
        
        // Extraer el array de comunas desde la propiedad 'comunasCorregimientos'
        if (responseData.containsKey('comunasCorregimientos')) {
          final List<dynamic> comunas = responseData['comunasCorregimientos'];
          return List<Map<String, dynamic>>.from(comunas);
        } else {
          logger.e('La respuesta no contiene la propiedad "comunasCorregimientos"');
          return [];
        }
      } else {
        logger.e('Error al buscar comunas: ${response.body}');
        return [];
      }
    } catch (e) {
      logger.e('Error de conexión al buscar comunas: $e');
      return [];
    }
  }

  Future<void> _fetchBarrios() async {
    setState(() => _isLoading = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      final response = await http.get(
        Uri.parse('${GlobalConfig.apiHost}/barrio'), // URL de la API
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
        logger.e('Error al obtener barrios: ${response.body}');
        _showError('Error al obtener barrios');
      }
    } catch (e) {
      logger.e('Error de conexión: $e');
      _showError('Error de conexión');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _addBarrio() async {
    final String nombre = _nombreController.text.trim();
    if (nombre.isEmpty) {
      _showError('El nombre no puede estar vacío');
      return;
    }

    if (_selectedComuna == null) {
      _showError('Debe seleccionar una comuna/corregimiento');
      return;
    }

    setState(() => _isLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      final response = await http.post(
        Uri.parse('${GlobalConfig.apiHost}/barrio'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: json.encode({
          'nombre': nombre,
          'comunaCorregimiento': _selectedComuna!['id']
        }),
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        logger.i('Barrio creado: ${response.body}');
        _nombreController.clear();
        setState(() {
          _selectedComuna = null;
        });
        _fetchBarrios(); // Recargar lista
        _showMessage('Barrio creado con éxito');
      } else {
        logger.e('Error al crear barrio: ${response.body}');
        _showError('No se pudo crear el barrio');
      }
    } catch (e) {
      logger.e('Error de conexión: $e');
      _showError('Error de conexión');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _editBarrio(String id, String nuevoNombre, Map<String, dynamic>? nuevaComuna) async {
    if (nuevoNombre.trim().isEmpty) {
      _showError('El nombre no puede estar vacío');
      return;
    }

    if (nuevaComuna == null) {
      _showError('Debe seleccionar una comuna/corregimiento');
      return;
    }

    setState(() => _isLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      final Map<String, dynamic> datosActualizados = {
        'nombre': nuevoNombre,
        'comunaCorregimiento': nuevaComuna['id']
      };

      final response = await http.patch(
        Uri.parse('${GlobalConfig.apiHost}/barrio/$id'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: json.encode(datosActualizados),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        _fetchBarrios();
        _showMessage('Barrio actualizado con éxito');
      } else {
        logger.e('Error al actualizar barrio: ${response.body}');
        _showError('Error al actualizar barrio');
      }
    } catch (e) {
      logger.e('Error de conexión: $e');
      _showError('Error de conexión');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _deleteBarrio(String id) async {
    setState(() => _isLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      final response = await http.patch(
        Uri.parse('${GlobalConfig.apiHost}/barrio/estado/$id'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        _fetchBarrios();
        _showMessage('Barrio eliminado con éxito');
      } else {
        logger.e('Error al eliminar barrio: ${response.body}');
        _showError('Error al eliminar barrio');
      }
    } catch (e) {
      logger.e('Error de conexión: $e');
      _showError('Error de conexión');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _showEditDialog(String id, String nombreActual, Map<String, dynamic>? comunaActual) {
    final TextEditingController editController = TextEditingController(text: nombreActual);
    Map<String, dynamic>? comunaSeleccionada = comunaActual;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('Editar Barrio'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: editController,
                      decoration: const InputDecoration(
                        labelText: 'Nuevo nombre',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    
                    // Autocomplete para actualizar la comuna
                    Autocomplete<Map<String, dynamic>>(
                      optionsBuilder: (TextEditingValue textEditingValue) async {
                        if (textEditingValue.text.isEmpty) {
                          return const Iterable<Map<String, dynamic>>.empty();
                        }
                        final List<Map<String, dynamic>> options = await _searchComunas(textEditingValue.text);
                        return options;
                      },
                      displayStringForOption: (Map<String, dynamic> option) => option['nombre'] ?? 'Sin nombre',
                      initialValue: TextEditingValue(
                        text: comunaSeleccionada != null ? comunaSeleccionada!['nombre'] : '',
                      ),
                      fieldViewBuilder: (BuildContext context, TextEditingController textEditingController,
                          FocusNode focusNode, VoidCallback onFieldSubmitted) {
                        return TextField(
                          controller: textEditingController,
                          focusNode: focusNode,
                          decoration: const InputDecoration(
                            labelText: 'Actualizar Comuna/Corregimiento',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.search),
                          ),
                          onSubmitted: (String value) {
                            onFieldSubmitted();
                          },
                        );
                      },
                      onSelected: (Map<String, dynamic> selection) {
                        setState(() {
                          comunaSeleccionada = selection;
                        });
                      },
                      optionsViewBuilder: (BuildContext context, AutocompleteOnSelected<Map<String, dynamic>> onSelected,
                          Iterable<Map<String, dynamic>> options) {
                        return Align(
                          alignment: Alignment.topLeft,
                          child: Material(
                            elevation: 4.0,
                            child: Container(
                              width: 300,
                              constraints: const BoxConstraints(maxHeight: 200),
                              child: ListView.builder(
                                shrinkWrap: true,
                                itemCount: options.length,
                                itemBuilder: (BuildContext context, int index) {
                                  final option = options.elementAt(index);
                                  return ListTile(
                                    title: Text(option['nombre'] ?? 'Sin nombre'),
                                    onTap: () {
                                      onSelected(option);
                                    },
                                  );
                                },
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                    
                    // Mostrar la comuna seleccionada para editar
                    if (comunaSeleccionada != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 8.0),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.blue.withOpacity(0.1),
                            border: Border.all(color: Colors.blue),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.location_city, size: 16, color: Colors.blue),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  '${comunaSeleccionada!['zona'] == 'urbana' ? 'Comuna' : 'Vereda'}: ${comunaSeleccionada!['nombre']}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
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
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancelar'),
                ),
                ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    _editBarrio(id, editController.text, comunaSeleccionada);
                  },
                  child: const Text('Actualizar'),
                ),
              ],
            );
          },
        );
      },
    );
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
      // appBar: AppBar(title: const Text('Gestión de Barrios')),
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(37.0),
        child: AppBar(
          elevation: 0,
          backgroundColor: const Color(0xFF010066),
          iconTheme: const IconThemeData(color: Colors.white),
          title: const Text('Gestión de Barrios', style: TextStyle(color: Colors.white, fontSize: 16)),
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
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              // Campo de entrada
              TextField(
                controller: _nombreController,
                decoration: const InputDecoration(
                  labelText: 'Nombre del Barrio',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),

              // Autocomplete para seleccionar comuna con búsqueda
              Autocomplete<Map<String, dynamic>>(
                optionsBuilder: (TextEditingValue textEditingValue) async {
                  if (textEditingValue.text.isEmpty) {
                    return const Iterable<Map<String, dynamic>>.empty();
                  }
                  // Busca comunas en tiempo real
                  final List<Map<String, dynamic>> options = await _searchComunas(textEditingValue.text);
                  return options;
                },
                displayStringForOption: (Map<String, dynamic> option) => option['nombre'] ?? 'Sin nombre',
                fieldViewBuilder: (BuildContext context, TextEditingController textEditingController,
                    FocusNode focusNode, VoidCallback onFieldSubmitted) {
                  return TextField(
                    controller: textEditingController,
                    focusNode: focusNode,
                    decoration: const InputDecoration(
                      labelText: 'Buscar Comuna/Corregimiento',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.search),
                    ),
                    onSubmitted: (String value) {
                      onFieldSubmitted();
                    },
                  );
                },
                onSelected: (Map<String, dynamic> selection) {
                  setState(() {
                    _selectedComuna = selection;
                  });
                },
                optionsViewBuilder: (BuildContext context, AutocompleteOnSelected<Map<String, dynamic>> onSelected,
                    Iterable<Map<String, dynamic>> options) {
                  return Align(
                    alignment: Alignment.topLeft,
                    child: Material(
                      elevation: 4.0,
                      child: Container(
                        width: 300,
                        constraints: const BoxConstraints(maxHeight: 200),
                        child: ListView.builder(
                          shrinkWrap: true,
                          itemCount: options.length,
                          itemBuilder: (BuildContext context, int index) {
                            final option = options.elementAt(index);
                            return ListTile(
                              title: Text(option['nombre'] ?? 'Sin nombre'),
                              onTap: () {
                                onSelected(option);
                              },
                            );
                          },
                        ),
                      ),
                    ),
                  );
                },
              ),

              // Mostrar la comuna seleccionada
              if (_selectedComuna != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8.0),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.blue.withOpacity(0.1),
                      border: Border.all(color: Colors.blue),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.location_city, color: Colors.blue),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${_selectedComuna!['zona'] == 'urbana' ? 'Comuna' : 'Vereda'} seleccionada: ${_selectedComuna!['nombre']}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, color: Colors.red),
                          onPressed: () {
                            setState(() {
                              _selectedComuna = null;
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                ),

              const SizedBox(height: 16),

              ElevatedButton(
                onPressed: _isLoading ? null : _addBarrio,
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size.fromHeight(50),
                ),
                child: const Text('Crear Barrio'),
              ),

              const SizedBox(height: 20),

              _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : Container(
                      height: 300, // Altura fija o usa MediaQuery para hacerlo responsive
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: _barrios.length,
                        itemBuilder: (context, index) {
                          final barrio = _barrios[index];
                          return Card(
                            elevation: 3,
                            margin: const EdgeInsets.symmetric(vertical: 6),
                            child: ListTile(
                              title: Text(barrio['nombre']),
                              subtitle: Text(
                                barrio['comunaCorregimiento'] != null
                                    ? '${barrio['comunaCorregimiento']['zona'] == 'urbana' ? 'Comuna' : 'Vereda'}: ${barrio['comunaCorregimiento']['nombre']}'
                                    : 'Sin comuna/vereda asignada',
                              ),
                              
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.edit, color: Colors.blue),
                                    onPressed: () => _showEditDialog(
                                      barrio['id'], 
                                      barrio['nombre'],
                                      barrio['comunaCorregimiento'],  // También actualizar aquí
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete, color: Colors.red),
                                    onPressed: () => _deleteBarrio(barrio['id']),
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
      ),
    );
  }
}

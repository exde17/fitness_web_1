import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fitness/utils/config.dart';
import 'package:fitness/utils/customDrawer.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:google_fonts/google_fonts.dart';

class EstadisticasGeneroScreen extends StatefulWidget {
  const EstadisticasGeneroScreen({super.key});

  @override
  State<EstadisticasGeneroScreen> createState() => _EstadisticasGeneroScreenState();
}

class _EstadisticasGeneroScreenState extends State<EstadisticasGeneroScreen> {
  bool _isLoading = true;
  bool _hasError = false;
  Map<String, dynamic> _estadisticas = {};
  
  // Opciones para el menú de selección
  final List<String> _categorias = ['General', 'Por Barrio', 'Por Zona'];
  String _categoriaSeleccionada = 'General';
  
  // Opciones para el tipo de gráfico
  final List<String> _tiposGrafico = ['Gráfico de Torta', 'Gráfico de Barras'];
  String _tipoGraficoSeleccionado = 'Gráfico de Torta';
  
  // Para la selección de barrio o zona específica
  String? _barrioSeleccionado;
  String? _zonaSeleccionada;
  List<String> _barrios = [];
  List<String> _zonas = [];

  @override
  void initState() {
    super.initState();
    _fetchEstadisticas();
  }

  Future<void> _fetchEstadisticas() async {
    setState(() {
      _isLoading = true;
      _hasError = false;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      final response = await http.get(
        Uri.parse('${GlobalConfig.apiHost}/asistencia/estadisticas/genero'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);
        
        // Extraer lista de barrios y zonas para los selectores
        final List<String> barrios = (data['byBarrio'] as List)
            .map((item) => item['barrio'] as String)
            .toList();
        
        final List<String> zonas = (data['byZona'] as List)
            .map((item) => item['zona'] as String)
            .toList();

        setState(() {
          _estadisticas = data;
          _barrios = barrios;
          _zonas = zonas;
          _barrioSeleccionado = barrios.isNotEmpty ? barrios[0] : null;
          _zonaSeleccionada = zonas.isNotEmpty ? zonas[0] : null;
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

  @override
  Widget build(BuildContext context) {
    // Obtener dimensiones de la pantalla para diseño responsive
    final Size screenSize = MediaQuery.of(context).size;
    final double screenWidth = screenSize.width;
    final double screenHeight = screenSize.height;

    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(56.0),
        child: AppBar(
          title: Text(
            'Estadísticas por Género',
            style: GoogleFonts.lato(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
          backgroundColor: const Color(0xFF010066),
          iconTheme: const IconThemeData(color: Colors.white),
        ),
      ),
      drawer: const CustomDrawer(),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _hasError
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.error_outline, size: 60, color: Colors.red),
                      const SizedBox(height: 16),
                      Text(
                        'Error al cargar los datos',
                        style: GoogleFonts.lato(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ElevatedButton(
                        onPressed: _fetchEstadisticas,
                        child: const Text('Reintentar'),
                      ),
                    ],
                  ),
                )
              : Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        const Color(0xFF010066).withOpacity(0.8),
                        Colors.indigo.shade900,
                      ],
                    ),
                  ),
                  child: SafeArea(
                    child: Padding(
                      padding: EdgeInsets.all(screenWidth * 0.04),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Tarjeta para opciones de visualización
                          Card(
                            elevation: 4,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Padding(
                              padding: EdgeInsets.all(screenWidth * 0.04),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Opciones de visualización',
                                    style: GoogleFonts.lato(
                                      fontSize: screenWidth * 0.045,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  
                                  // Selector de categoría
                                  DropdownButtonFormField<String>(
                                    decoration: InputDecoration(
                                      labelText: 'Categoría',
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      contentPadding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 8,
                                      ),
                                    ),
                                    value: _categoriaSeleccionada,
                                    items: _categorias.map((String categoria) {
                                      return DropdownMenuItem<String>(
                                        value: categoria,
                                        child: Text(categoria),
                                      );
                                    }).toList(),
                                    onChanged: (String? newValue) {
                                      if (newValue != null) {
                                        setState(() {
                                          _categoriaSeleccionada = newValue;
                                        });
                                      }
                                    },
                                  ),
                                  const SizedBox(height: 12),
                                  
                                  // Selector de barrio (solo visible cuando se selecciona "Por Barrio")
                                  if (_categoriaSeleccionada == 'Por Barrio' && _barrios.isNotEmpty)
                                    Column(
                                      children: [
                                        DropdownButtonFormField<String>(
                                          decoration: InputDecoration(
                                            labelText: 'Barrio',
                                            border: OutlineInputBorder(
                                              borderRadius: BorderRadius.circular(8),
                                            ),
                                            contentPadding: const EdgeInsets.symmetric(
                                              horizontal: 12,
                                              vertical: 8,
                                            ),
                                          ),
                                          value: _barrioSeleccionado,
                                          items: _barrios.map((String barrio) {
                                            return DropdownMenuItem<String>(
                                              value: barrio,
                                              child: Text(
                                                barrio,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            );
                                          }).toList(),
                                          onChanged: (String? newValue) {
                                            if (newValue != null) {
                                              setState(() {
                                                _barrioSeleccionado = newValue;
                                              });
                                            }
                                          },
                                        ),
                                        const SizedBox(height: 12),
                                      ],
                                    ),
                                  
                                  // Selector de zona (solo visible cuando se selecciona "Por Zona")
                                  if (_categoriaSeleccionada == 'Por Zona' && _zonas.isNotEmpty)
                                    Column(
                                      children: [
                                        DropdownButtonFormField<String>(
                                          decoration: InputDecoration(
                                            labelText: 'Zona',
                                            border: OutlineInputBorder(
                                              borderRadius: BorderRadius.circular(8),
                                            ),
                                            contentPadding: const EdgeInsets.symmetric(
                                              horizontal: 12,
                                              vertical: 8,
                                            ),
                                          ),
                                          value: _zonaSeleccionada,
                                          items: _zonas.map((String zona) {
                                            return DropdownMenuItem<String>(
                                              value: zona,
                                              child: Text(zona),
                                            );
                                          }).toList(),
                                          onChanged: (String? newValue) {
                                            if (newValue != null) {
                                              setState(() {
                                                _zonaSeleccionada = newValue;
                                              });
                                            }
                                          },
                                        ),
                                        const SizedBox(height: 12),
                                      ],
                                    ),
                                  
                                  // Selector de tipo de gráfico
                                  DropdownButtonFormField<String>(
                                    decoration: InputDecoration(
                                      labelText: 'Tipo de Gráfico',
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      contentPadding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 8,
                                      ),
                                    ),
                                    value: _tipoGraficoSeleccionado,
                                    items: _tiposGrafico.map((String tipo) {
                                      return DropdownMenuItem<String>(
                                        value: tipo,
                                        child: Text(tipo),
                                      );
                                    }).toList(),
                                    onChanged: (String? newValue) {
                                      if (newValue != null) {
                                        setState(() {
                                          _tipoGraficoSeleccionado = newValue;
                                        });
                                      }
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ),
                          
                          const SizedBox(height: 16),
                          
                          // Tarjeta para el gráfico
                          Expanded(
                            child: Card(
                              elevation: 4,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Padding(
                                padding: EdgeInsets.all(screenWidth * 0.04),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _getTituloGrafico(),
                                      style: GoogleFonts.lato(
                                        fontSize: screenWidth * 0.045,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'Distribución por género',
                                      style: GoogleFonts.lato(
                                        fontSize: screenWidth * 0.035,
                                        color: Colors.grey[600],
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    
                                    // Contenedor del gráfico
                                    Expanded(
                                      child: _buildChart(),
                                    ),
                                  ],
                                ),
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

  // Método para obtener el título del gráfico según la selección
  String _getTituloGrafico() {
    switch (_categoriaSeleccionada) {
      case 'General':
        return 'Estadísticas Generales';
      case 'Por Barrio':
        return 'Estadísticas del Barrio: ${_barrioSeleccionado ?? ""}';
      case 'Por Zona':
        return 'Estadísticas de la Zona: ${_zonaSeleccionada ?? ""}';
      default:
        return 'Estadísticas';
    }
  }

  // Método para construir el gráfico según las selecciones
  Widget _buildChart() {
    // Obtener los datos según la categoría seleccionada
    List<Map<String, dynamic>> datos = _getDatosSegunCategoria();
    
    // Si no hay datos, mostrar mensaje
    if (datos.isEmpty) {
      return const Center(
        child: Text(
          'No hay datos disponibles para mostrar',
          style: TextStyle(fontSize: 16),
          textAlign: TextAlign.center,
        ),
      );
    }

    // Filtrar datos con count > 0 para no mostrar categorías vacías
    datos = datos.where((item) => item['count'] > 0).toList();
    
    if (datos.isEmpty) {
      return const Center(
        child: Text(
          'No hay datos con valores mayores a cero para mostrar',
          style: TextStyle(fontSize: 16),
          textAlign: TextAlign.center,
        ),
      );
    }

    // Construir el gráfico según el tipo seleccionado
    if (_tipoGraficoSeleccionado == 'Gráfico de Torta') {
      return _buildPieChart(datos);
    } else {
      return _buildBarChart(datos);
    }
  }

  // Método para obtener los datos según la categoría seleccionada
  List<Map<String, dynamic>> _getDatosSegunCategoria() {
    if (_estadisticas.isEmpty) return [];

    switch (_categoriaSeleccionada) {
      case 'General':
        return List<Map<String, dynamic>>.from(_estadisticas['general'] ?? []);
      
      case 'Por Barrio':
        if (_barrioSeleccionado == null) return [];
        
        final barrioData = (_estadisticas['byBarrio'] as List?)?.firstWhere(
          (item) => item['barrio'] == _barrioSeleccionado,
          orElse: () => {'statistics': []},
        );
        
        return List<Map<String, dynamic>>.from(barrioData?['statistics'] ?? []);
      
      case 'Por Zona':
        if (_zonaSeleccionada == null) return [];
        
        final zonaData = (_estadisticas['byZona'] as List?)?.firstWhere(
          (item) => item['zona'] == _zonaSeleccionada,
          orElse: () => {'statistics': []},
        );
        
        return List<Map<String, dynamic>>.from(zonaData?['statistics'] ?? []);
      
      default:
        return [];
    }
  }

  // Método para construir el gráfico de torta
  Widget _buildPieChart(List<Map<String, dynamic>> datos) {
    // Colores para cada género
    final Map<String, Color> colorMap = {
      'Mujer': Colors.pinkAccent,
      'Hombre': Colors.blueAccent,
      'No especificado': Colors.grey,
    };

    // Calcular el total para los porcentajes
    final int total = datos.fold(0, (sum, item) => sum + (item['count'] as int));

    return Column(
      children: [
        Expanded(
          child: PieChart(
            PieChartData(
              sectionsSpace: 2,
              centerSpaceRadius: 40,
              sections: datos.map((item) {
                final String gender = item['gender'];
                final int count = item['count'];
                final double percentage = total > 0 ? (count / total) * 100 : 0;
                
                return PieChartSectionData(
                  color: colorMap[gender] ?? Colors.grey,
                  value: count.toDouble(),
                  title: '${percentage.toStringAsFixed(1)}%',
                  radius: 100,
                  titleStyle: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                );
              }).toList(),
            ),
          ),
        ),
        const SizedBox(height: 16),
        // Leyenda
        Wrap(
          spacing: 16,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: datos.map((item) {
            final String gender = item['gender'];
            final int count = item['count'];
            
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    color: colorMap[gender] ?? Colors.grey,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 4),
                Text('$gender: $count'),
              ],
            );
          }).toList(),
        ),
      ],
    );
  }

  // Método para construir el gráfico de barras
  Widget _buildBarChart(List<Map<String, dynamic>> datos) {
    // Colores para cada género
    final Map<String, Color> colorMap = {
      'Mujer': Colors.pinkAccent,
      'Hombre': Colors.blueAccent,
      'No especificado': Colors.grey,
    };

    // Encontrar el valor máximo para escalar el gráfico
    final int maxValue = datos.fold(0, (max, item) {
      final int count = item['count'];
      return count > max ? count : max;
    });

    return Padding(
      padding: const EdgeInsets.only(top: 16, right: 16),
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          maxY: maxValue * 1.2, // Añadir espacio extra arriba
          barTouchData: BarTouchData(
            enabled: true,
            touchTooltipData: BarTouchTooltipData(
              tooltipBgColor: Colors.blueGrey.withOpacity(0.8),
              getTooltipItem: (group, groupIndex, rod, rodIndex) {
                final Map<String, dynamic> item = datos[groupIndex];
                return BarTooltipItem(
                  '${item['gender']}: ${item['count']}',
                  const TextStyle(color: Colors.white),
                );
              },
            ),
          ),
          titlesData: FlTitlesData(
            show: true,
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, meta) {
                  if (value >= 0 && value < datos.length) {
                    return Padding(
                      padding: const EdgeInsets.only(top: 8.0),
                      child: Text(
                        datos[value.toInt()]['gender'],
                        style: const TextStyle(
                          color: Colors.black,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    );
                  }
                  return const Text('');
                },
                reservedSize: 40,
              ),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, meta) {
                  if (value == 0) return const Text('0');
                  if (value % (maxValue > 10 ? 5 : 1) == 0) {
                    return Text(
                      value.toInt().toString(),
                      style: const TextStyle(
                        color: Colors.black,
                        fontSize: 10,
                      ),
                    );
                  }
                  return const Text('');
                },
                reservedSize: 30,
              ),
            ),
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
          ),
          borderData: FlBorderData(
            show: false,
          ),
          barGroups: List.generate(datos.length, (index) {
            final Map<String, dynamic> item = datos[index];
            final String gender = item['gender'];
            final int count = item['count'];
            
            return BarChartGroupData(
              x: index,
              barRods: [
                BarChartRodData(
                  toY: count.toDouble(),
                  color: colorMap[gender] ?? Colors.grey,
                  width: 22,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(6),
                    topRight: Radius.circular(6),
                  ),
                ),
              ],
            );
          }),
        ),
      ),
    );
  }
}

import 'dart:convert';
import 'package:fitness/auth/auth_service.dart';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fitness/utils/config.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';

class ProgresoGrafico extends StatefulWidget {
  const ProgresoGrafico({super.key});

  @override
  State<ProgresoGrafico> createState() => _ProgresoGraficoState();
}

class _ProgresoGraficoState extends State<ProgresoGrafico> {
  List<Map<String, dynamic>> _mediciones = [];
  bool _isLoading = true;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _initializeLocale();
  }

  Future<void> _initializeLocale() async {
    await initializeDateFormatting('es', null);
    _fetchData();
  }

  Future<void> _fetchData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      final response = await http.get(
        Uri.parse('${GlobalConfig.apiHost}/caracterizacion/user'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final List<dynamic> data = json.decode(response.body);
        logger.d('Datos cargados: $data');

        // Ordenar los datos por fecha
        data.sort((a, b) => a['createdAt'].compareTo(b['createdAt']));

        setState(() {
          _mediciones = List<Map<String, dynamic>>.from(data);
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

  Widget _buildGraph(String title, List<FlSpot> spots, Color color) {
  // Obtener meses únicos ordenados en español
  List<String> mesesUnicos = _mediciones
      .map((m) => DateFormat.MMM('es').format(DateTime.parse(m['createdAt'])))
      .toSet()
      .toList();

  return Column(
    children: [
      Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      const SizedBox(height: 10),
      SizedBox(
        height: 250,
        child: LineChart(
          LineChartData(
            titlesData: FlTitlesData(
              leftTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: true, reservedSize: 40),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  getTitlesWidget: (double value, TitleMeta meta) {
                    int index = value.toInt();
                    if (index < 0 || index >= mesesUnicos.length) return const Text("");

                    return Text(
                      mesesUnicos[index], // Solo meses únicos en español
                      style: const TextStyle(fontSize: 12),
                    );
                  },
                  reservedSize: 25,
                ),
              ),
            ),
            borderData: FlBorderData(show: true),
            lineBarsData: [
              LineChartBarData(
                spots: spots,
                isCurved: true,
                color: color,
                dotData: const FlDotData(show: true),
                belowBarData: BarAreaData(show: false),
              ),
            ],
          ),
        ),
      ),
    ],
  );
}


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: PreferredSize(
            preferredSize:
                const Size.fromHeight(37.0), // Adjust height as needed
            child: AppBar(
              elevation: 0, // Quitar sombra
              backgroundColor:
                  const Color(0xFF010066), // FF es la opacidad al 100%
              iconTheme: const IconThemeData(
                  color: Colors.white), // Aquí se cambia a blanco
              //icon
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: 16.0),
                  child: Image.asset(
                    'assets/img/modelo.jpg', // Ruta de la imagen en assets
                    height: 100, // Ajusta el tamaño de la imagen
                    width: 180,
                  ),
                ),
              ],
            ),
          ),
      // appBar: AppBar(title: const Text("Progreso de Caracterización")),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _hasError
              ? const Center(child: Text("Error al cargar los datos"))
              : SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      children: [
                        _buildGraph("Evolución del IMC", _getIMCData(), Colors.blue),
                        const SizedBox(height: 20),
                        _buildGraph("Evolución del ICC", _getICCData(), Colors.red),
                        const SizedBox(height: 20),
                        _buildGraph("Evolución del Peso", _getPesoData(), Colors.green),
                      ],
                    ),
                  ),
                ),
    );
  }

  List<FlSpot> _getIMCData() {
    List<FlSpot> spots = [];
    for (int i = 0; i < _mediciones.length; i++) {
      double peso = double.parse(_mediciones[i]['peso']);
      double estatura = double.parse(_mediciones[i]['estatura']) / 100; // Convertir a metros
      double imc = peso / (estatura * estatura);
      spots.add(FlSpot(i.toDouble(), imc));
    }
    return spots;
  }

  List<FlSpot> _getICCData() {
    List<FlSpot> spots = [];
    for (int i = 0; i < _mediciones.length; i++) {
      double cintura = double.parse(_mediciones[i]['perimetroAbdominalCintura']);
      double cadera = double.parse(_mediciones[i]['perimetroCadera']);
      double icc = cintura / cadera;
      spots.add(FlSpot(i.toDouble(), icc));
    }
    return spots;
  }

  List<FlSpot> _getPesoData() {
    List<FlSpot> spots = [];
    for (int i = 0; i < _mediciones.length; i++) {
      double peso = double.parse(_mediciones[i]['peso']);
      spots.add(FlSpot(i.toDouble(), peso));
    }
    return spots;
  }

  // Widget _buildGraph(String title, List<FlSpot> spots, Color color) {
  //   return Column(
  //     children: [
  //       Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
  //       const SizedBox(height: 10),
  //       SizedBox(
  //         height: 250,
  //         child: LineChart(
  //           LineChartData(
  //             titlesData: FlTitlesData(
  //               leftTitles: const AxisTitles(
  //                 sideTitles: SideTitles(showTitles: true, reservedSize: 40),
  //               ),
  //               bottomTitles: AxisTitles(
  //                 sideTitles: SideTitles(
  //                   showTitles: true,
  //                   getTitlesWidget: (double value, TitleMeta meta) {
  //                     if (value < 0 || value >= _mediciones.length) return const Text("");

  //                     DateTime date = DateTime.parse(_mediciones[value.toInt()]['createdAt']);
  //                     return Text(
  //                       DateFormat.MMM('es').format(date), // Mes en español
  //                       style: const TextStyle(fontSize: 12),
  //                     );
  //                   },
  //                   reservedSize: 25,
  //                 ),
  //               ),
  //             ),
  //             borderData: FlBorderData(show: true),
  //             lineBarsData: [
  //               LineChartBarData(
  //                 spots: spots,
  //                 isCurved: true,
  //                 color: color,
  //                 dotData: const FlDotData(show: true),
  //                 belowBarData: BarAreaData(show: false),
  //               ),
  //             ],
  //           ),
  //         ),
  //       ),
  //     ],
  //   );
  // }
}

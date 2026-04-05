import 'dart:convert';
import 'package:fitness/rutes.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:logger/logger.dart';
import 'config.dart';

class HttpService {
  static final Logger _logger = Logger();
  static final HttpService _instance = HttpService._internal();

  // Añade estas variables al principio de la clase
  static Map<String, int> _lastRequestTime = {};
  static Map<String, int> _retryDelay = {};
  static const int _minDelay = 1000; // 1 segundo

  factory HttpService() {
    return _instance;
  }

  HttpService._internal();

  // Método para GET con manejo automático de errores
  Future<http.Response> get(String endpoint, {Map<String, String>? headers}) async {
    try {
      // Verificar si necesitamos esperar antes de hacer otra petición
      final now = DateTime.now().millisecondsSinceEpoch;
      final lastTime = _lastRequestTime[endpoint] ?? 0;
      final elapsed = now - lastTime;

      if (elapsed < 1000) { // Espera al menos 1 segundo entre peticiones
        await Future.delayed(Duration(milliseconds: 1000 - elapsed));
      }

      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      final Map<String, String> requestHeaders = {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
        ...?headers,
      };

      // Asegúrate de que no haya doble barra cuando se une la URL base con el endpoint
      String url = endpoint.startsWith('/') 
          ? '${GlobalConfig.apiHost}$endpoint'
          : '${GlobalConfig.apiHost}/$endpoint';
          
      final response = await http.get(
        Uri.parse(url),
        headers: requestHeaders,
      );

      // Registrar el tiempo de esta petición
      _lastRequestTime[endpoint] = DateTime.now().millisecondsSinceEpoch;

      return await _handleResponse(response);
    } catch (e) {
      _logger.e('Error en petición GET: $e');
      rethrow;
    }
  }

  // Método para POST con manejo automático de errores
  Future<http.Response> post(String endpoint, dynamic body, {Map<String, String>? headers}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      final Map<String, String> requestHeaders = {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
        ...?headers,
      };

      final response = await http.post(
        Uri.parse('${GlobalConfig.apiHost}$endpoint'),
        headers: requestHeaders,
        body: json.encode(body),
      );

      return await _handleResponse(response);
    } catch (e) {
      _logger.e('Error en petición POST: $e');
      rethrow;
    }
  }

  // Método para PATCH con manejo automático de errores
  Future<http.Response> patch(String endpoint, dynamic body, {Map<String, String>? headers}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      final Map<String, String> requestHeaders = {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
        ...?headers,
      };

      final response = await http.patch(
        Uri.parse('${GlobalConfig.apiHost}$endpoint'),
        headers: requestHeaders,
        body: json.encode(body),
      );

      return await _handleResponse(response);
    } catch (e) {
      _logger.e('Error en petición PATCH: $e');
      rethrow;
    }
  }

  // Método para DELETE con manejo automático de errores
  Future<http.Response> delete(String endpoint, {Map<String, String>? headers}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      final Map<String, String> requestHeaders = {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
        ...?headers,
      };

      final response = await http.delete(
        Uri.parse('${GlobalConfig.apiHost}$endpoint'),
        headers: requestHeaders,
      );

      return await _handleResponse(response);
    } catch (e) {
      _logger.e('Error en petición DELETE: $e');
      rethrow;
    }
  }

  // Método centralizado para manejar respuestas y errores
  Future<http.Response> _handleResponse(http.Response response) async {
    if (response.statusCode == 429) {
      final String endpoint = response.request?.url.path ?? '';

      // Calcula el tiempo de espera (duplicándolo en cada intento)
      _retryDelay[endpoint] = (_retryDelay[endpoint] ?? _minDelay) * 2;
      final delay = _retryDelay[endpoint]!;

      _logger.w('429 Too Many Requests. Waiting for $delay ms before retry...');
      await Future.delayed(Duration(milliseconds: delay));

      // Reintenta la petición
      final retryResponse = await http.get(
        response.request!.url,
        headers: response.request!.headers,
      );

      return retryResponse;
    }

    // Resetear el tiempo de espera si la petición fue exitosa
    if (response.statusCode >= 200 && response.statusCode < 300) {
      final String endpoint = response.request?.url.path ?? '';
      _retryDelay[endpoint] = _minDelay;
    }

    if (response.statusCode == 401) {
      _logger.w('Token expirado o no válido (401). Redirigiendo al login...');

      // Limpiar datos de sesión
      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();

      // Programar la navegación para el siguiente ciclo de eventos
      Future.microtask(() {
        // Buscar el contexto de la aplicación para la navegación
        final context = navigatorKey.currentContext;
        if (context != null && context.mounted) {
          // Mostrar una notificación al usuario
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('La sesión ha expirado. Por favor inicia sesión nuevamente.'),
              backgroundColor: Colors.red,
              duration: Duration(seconds: 3),
            ),
          );

          // Navegar al login
          Navigator.of(context).pushNamedAndRemoveUntil(
            Rutes.login,
            (route) => false, // Elimina todas las rutas anteriores
          );
        }
      });
    }

    return response;
  }
}

// Clave global del navegador para acceder al contexto desde cualquier lugar
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
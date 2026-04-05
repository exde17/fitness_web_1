import 'package:fitness/rutes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'utils/http_service.dart'; // Importa el servicio HTTP

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey, // Añade la clave global para la navegación
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: const Color.fromARGB(255, 29, 8, 188)),
      initialRoute: Rutes.login,
      onGenerateRoute: Rutes.generateRoute,
      // Configuración de localización para soportar español
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('es', 'ES'), // Español
        Locale('en', 'US'), // Inglés (como alternativa)
      ],
      locale: const Locale('es', 'ES'), // Establece español como idioma predeterminado
    );
  }
}
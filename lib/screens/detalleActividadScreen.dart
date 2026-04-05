import 'package:flutter/material.dart';

class DetalleActividadScreen extends StatelessWidget {
  final Map<String, dynamic> actividad;

  const DetalleActividadScreen({super.key, required this.actividad});

  @override
  Widget build(BuildContext context) {
    final nombre = actividad['tipoActividad']['nombre'] ?? 'Sin nombre';
    final fecha = actividad['fecha'] ?? 'Fecha no especificada';
    final hora = actividad['hora'] ?? 'Hora no especificada';
    final parqueNombre = actividad['parque']['nombre'] ?? 'Parque no especificado';
    final estado = actividad['estado'] ? 'Activa' : 'Cancelada';
    final motivoCancelado = actividad['motivoCancelado'] ?? 'N/A';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detalle de Actividad'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              nombre,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 24,
              ),
            ),
            const SizedBox(height: 16),
            Text("📅 Fecha: $fecha"),
            Text("🕒 Hora: $hora"),
            Text("📍 Parque: $parqueNombre"),
            Text("Estado: $estado"),
            if (!actividad['estado']) Text("Motivo de cancelación: $motivoCancelado"),
          ],
        ),
      ),
    );
  }
}
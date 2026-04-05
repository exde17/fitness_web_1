
import 'package:fitness/auth/login.dart';
import 'package:fitness/auth/register_screen.dart';
import 'package:fitness/screens/actividad.dart';
import 'package:fitness/screens/actividades_calificadas_screen.dart';
import 'package:fitness/screens/admin_eventos_screen.dart';
import 'package:fitness/screens/asistenciaCedula.dart';
import 'package:fitness/screens/barrio.dart';
import 'package:fitness/screens/calificacion_ver_monitor.dart';
import 'package:fitness/screens/calificaciones_monitor_screen.dart';
import 'package:fitness/screens/calificar_actividades_screen.dart';
import 'package:fitness/screens/cambiar_password.dart';
import 'package:fitness/screens/caracterizacion.dart';
import 'package:fitness/screens/crear_encuesta_screen.dart';
import 'package:fitness/screens/crear_evento_screen.dart';
import 'package:fitness/screens/create-monitor.dart';
import 'package:fitness/screens/detalle_calificaciones_screen.dart';
import 'package:fitness/screens/estadisticas_asistencia_screen.dart';
import 'package:fitness/screens/estadisticas_genero_screen.dart';
import 'package:fitness/screens/generadorQr.dart';
import 'package:fitness/screens/inicio.dart';
import 'package:fitness/screens/inicioPendiente.dart';
import 'package:fitness/screens/leerQr.dart';
import 'package:fitness/screens/listaActividad.dart';
import 'package:fitness/screens/listaActividadPorFechas.dart';
import 'package:fitness/screens/listaMonitores.dart';
import 'package:fitness/screens/lista_encuestas_screen.dart';
import 'package:fitness/screens/monitor_activities_by_dates.dart';
import 'package:fitness/screens/par-q.dart';
import 'package:fitness/screens/parque.dart';
import 'package:fitness/screens/profile_update_screen.dart';
import 'package:fitness/screens/respuesta_caracterizacion.dart';
import 'package:fitness/screens/stadisticasCaracterizacion.dart';
import 'package:fitness/screens/tipo-actividad.dart';
import 'package:fitness/screens/userListAprobados.dart';
import 'package:fitness/screens/userListNoAprovados.dart';
import 'package:flutter/material.dart';

class Rutes {
  static const String home = '/';
  static const String login = '/login';
  static const String register = '/register';
  static const String caracterizacion = '/caracterizacion';
  static const String parqScreen = '/parqScreen';
  static const String respuestaCaracterizacion = '/respuestaCaracterizacion';
  static const String inicioPendiente = '/inicioPendiente';
  static const String userListAprobados = '/userListAprobados';
  static const String barrio = '/barrio';
  static const String parque = '/parque';
  static const String tipoActividad = '/tipo-actividad';
  static const String actividad = '/actividad';
  static const String listaActividades = '/lista-actividades';
  static const String miQr = '/mi-qr';
  static const String leerQr = '/leer-qr';
  static const String estadisticasCaracterizacion = '/estadisticas-caracterizacion';
  static const String userListNoAprobados = '/userListNoAprobados';
  static const String createMonitor = '/create-monitor';
  static const String asistenciaCedula = '/asistencia-cedula';
  static const String eventos = '/eventos';
  static const String adminEventos = '/admin-eventos';
  static const String perfil = '/perfil';
  static const String calificarActividades = '/calificar-actividades';
  static const String cambiarPasswordAdmin = '/cambiar-password-admin';
  static const String listActivitySuper = '/list-activity-super';
  static const String monitorActivitiesByDates = '/monitor-activities-by-dates';
  static const String listaMonitores = '/lista-monitores';
  static const String estadisticasAsistencia = '/estadisticas-asistencia';
  static const String misEstadisticasAsistencia = '/mis-estadisticas-asistencia';
  static const String detalleCalificacion = '/detalle-calificaciones';
  static const String actividadesCalificaciones = '/actividades-calificadas';
  static const String calificacionesMonitor = '/calificaciones-monitor';
  static const String createEncuesta = '/create-encuesta';
  static const String listaEncuestas = '/lista-encuestas';
  static const String calificacionVerMonitor = '/calificacion-ver-monitor';

  static Route<dynamic> generateRoute(RouteSettings settings) {
    switch (settings.name) {
      case home:
        return MaterialPageRoute(builder: (_) => const Inicio());
      case register:
        return MaterialPageRoute(builder: (_) => const RegisterScreen());
      case login:
        return MaterialPageRoute(builder: (_) => const LoginScreen());
      case caracterizacion:
        return MaterialPageRoute(builder: (_) => const CaracterizacionScreen(userId: '',));  
      case parqScreen:
        return MaterialPageRoute(builder: (_) => const ParqScreen());  
      case respuestaCaracterizacion:
        return MaterialPageRoute(builder: (_) => const RespuestaCaracterizacionScreen());  
      case inicioPendiente:
        return MaterialPageRoute(builder: (_) => const SolicitudEnProceso());  
      case userListAprobados:
        return MaterialPageRoute(builder: (_) => const UserListAprobadosScreen());
      case barrio:
        return MaterialPageRoute(builder: (_) => const BarrioScreen()); 
      case parque:
        return MaterialPageRoute(builder: (_) => const ParqueScreen());
      case tipoActividad:
        return MaterialPageRoute(builder: (_) => const TipoActividadScreen()); 
      case actividad:
        return MaterialPageRoute(builder: (_) => const CrearActividadScreen()); 
      case listaActividades:
        return MaterialPageRoute(builder: (_) => const ActividadesDiaScreen());  
      case miQr:
        return MaterialPageRoute(builder: (_) => const MiQRScreen());  
      case leerQr:
        return MaterialPageRoute(builder: (_) => const EscanearQRScreen()); 
      case estadisticasCaracterizacion:
        return MaterialPageRoute(builder: (_) => const ProgresoGrafico());  
      case userListNoAprobados:
        return MaterialPageRoute(builder: (_) => const UsuariosNoAprobadosScreen());
      case createMonitor:
        return MaterialPageRoute(builder: (_) => const CreateMonitorScreen());
      case asistenciaCedula:
        return MaterialPageRoute(builder: (_) => const RegistroAsistenciaScreen());  
      case eventos:
        return MaterialPageRoute(builder: (_) => const CrearEventoScreen());
      case adminEventos:
        return MaterialPageRoute(builder: (_) => const AdminEventosScreen());
      case perfil:
        return MaterialPageRoute(builder: (_) => const ProfileUpdateScreen());
      case calificarActividades:
         return MaterialPageRoute(builder: (_) => const CalificarActividadesScreen()); 
      case cambiarPasswordAdmin:
        return MaterialPageRoute(builder: (_) => const CambiarPasswordScreen());
      case listActivitySuper:
        return MaterialPageRoute(builder: (_) => const ActividadesPorFechasScreen());
      case monitorActivitiesByDates:
        return MaterialPageRoute(builder: (_) => const MonitorActivitiesByDatesScreen());
      case listaMonitores:
        return MaterialPageRoute(builder: (_) => const ListaMonitoresScreen());
      case estadisticasAsistencia:
        return MaterialPageRoute(builder: (_) => const EstadisticasGeneroScreen());
      case misEstadisticasAsistencia:
        return MaterialPageRoute(builder: (_) => const EstadisticasAsistenciaScreen());  
      case detalleCalificacion:
        return MaterialPageRoute(builder: (_) => const DetalleCalificacionesScreen(actividadId: '', fecha: '', promedio: 0,));
      case actividadesCalificaciones:
        return MaterialPageRoute(builder: (_) => const ActividadesCalificadasScreen());
      case calificacionesMonitor:
        return MaterialPageRoute(builder: (_) => const CalificacionesMonitorScreen());
      case createEncuesta:
        return MaterialPageRoute(builder: (_) => const CrearEncuestaScreen());
      case listaEncuestas:
        return MaterialPageRoute(builder: (_) => const ListaEncuestasScreen());
      case calificacionVerMonitor:
        return MaterialPageRoute(builder: (_) => const CalificacionesVerMonitorScreen());
      
      default:
          return MaterialPageRoute(
            builder: (_) => Scaffold(
              body: Center(child: Text('No route defined for ${settings.name}')),
            ),
          );
      }
    }
}

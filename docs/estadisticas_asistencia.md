# Pantalla de Estadísticas de Asistencia

## 📊 Descripción

He creado una pantalla completa de estadísticas de asistencia para los usuarios que muestra de forma visual y atractiva su historial de asistencias a las actividades.

## 🎯 Características

### 1. **Tarjetas de Resumen**
- ✅ Promedio mensual de asistencias
- ✅ Total de asistencias acumuladas
- ✅ Total de meses con asistencia registrada

### 2. **Gráfico de Barras**
- 📈 Muestra las asistencias por mes (últimos 6 meses)
- 🎨 Degradado de colores atractivo (azul a verde)
- 👆 Tooltip interactivo al tocar cada barra

### 3. **Gráfico Circular (Pie Chart)**
- 🎯 Distribución porcentual de asistencias por mes
- 🌈 Colores diferentes para cada mes
- 📋 Leyenda lateral con los nombres de los meses

### 4. **Detalle por Mes**
- 📅 Lista de todos los meses con asistencia
- 🗓️ Fechas específicas de cada asistencia
- 🏷️ Badges con cantidad de asistencias por mes

## 🚀 Cómo Navegar a la Pantalla

### Opción 1: Desde un botón en el menú
```dart
ElevatedButton(
  onPressed: () {
    Navigator.pushNamed(context, Rutes.misEstadisticasAsistencia);
  },
  child: const Text('Mis Estadísticas'),
)
```

### Opción 2: Desde un ListTile en un Drawer
```dart
ListTile(
  leading: const Icon(Icons.analytics),
  title: const Text('Mis Estadísticas'),
  onTap: () {
    Navigator.pop(context); // Cierra el drawer
    Navigator.pushNamed(context, Rutes.misEstadisticasAsistencia);
  },
)
```

### Opción 3: Desde un Card con GestureDetector
```dart
GestureDetector(
  onTap: () {
    Navigator.pushNamed(context, Rutes.misEstadisticasAsistencia);
  },
  child: Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          const Icon(Icons.bar_chart, size: 48),
          const SizedBox(height: 8),
          const Text('Ver Mis Estadísticas'),
        ],
      ),
    ),
  ),
)
```

### Opción 4: Desde un IconButton en AppBar
```dart
AppBar(
  title: const Text('Inicio'),
  actions: [
    IconButton(
      icon: const Icon(Icons.show_chart),
      onPressed: () {
        Navigator.pushNamed(context, Rutes.misEstadisticasAsistencia);
      },
    ),
  ],
)
```

## 📡 Endpoint Utilizado

```
GET /asistencia/estadisticas/promedio-mensual
```

**Respuesta esperada:**
```json
{
  "ok": true,
  "promedioMensual": 1.5,
  "totalAsistencias": 3,
  "totalMesesConAsistencia": 2,
  "detallesPorMes": [
    {
      "mes": "octubre 2025",
      "mesAnio": "2025-10",
      "cantidad": 1,
      "fechas": ["2025-10-05"]
    }
  ]
}
```

## 🎨 Diseño

- **Colores principales**: 
  - Azul: `#3498DB`
  - Verde: `#2ECC71`
  - Morado: `#9B59B6`
  - Gris oscuro: `#2C3E50`
  
- **Fuente**: Google Fonts - Poppins
- **Estilo**: Material Design con sombras suaves y bordes redondeados

## 🔄 Funcionalidades Adicionales

- ✅ **Pull to Refresh**: Desliza hacia abajo para actualizar los datos
- ✅ **Responsive**: Se adapta a diferentes tamaños de pantalla
- ✅ **Manejo de errores**: Muestra mensajes informativos si algo falla
- ✅ **Estado vacío**: Muestra un mensaje cuando no hay datos
- ✅ **Loading state**: Indicador de carga mientras obtiene los datos

## 📝 Archivos Creados/Modificados

1. ✅ **Creado**: `lib/screens/estadisticas_asistencia_screen.dart` - Pantalla completa con todos los gráficos
2. ✅ **Modificado**: `lib/rutes.dart` - Agregada nueva ruta `misEstadisticasAsistencia`

## 🎯 Ejemplo de Integración en un Menú

Si tienes un menú principal, puedes agregar esta opción:

```dart
// En tu pantalla de inicio o menú principal
GridView.count(
  crossAxisCount: 2,
  children: [
    // ... otros items del menú
    
    // Nuevo item para estadísticas
    _buildMenuItem(
      icon: Icons.analytics,
      title: 'Mis Estadísticas',
      subtitle: 'Ver mi progreso',
      color: const Color(0xFF3498DB),
      onTap: () {
        Navigator.pushNamed(context, Rutes.misEstadisticasAsistencia);
      },
    ),
  ],
)
```

## 🐛 Solución de Problemas

### Si no se cargan los datos:
1. Verifica que el usuario esté autenticado
2. Revisa que el token esté siendo enviado correctamente
3. Confirma que el endpoint `/asistencia/estadisticas/promedio-mensual` esté disponible
4. Revisa los logs en la consola con `logger.i()` y `logger.e()`

### Si las fechas se muestran incorrectamente:
- El formato esperado es ISO 8601: `"2025-10-05"`
- La pantalla formatea automáticamente las fechas a `dd/MM/yyyy`

## 🎉 ¡Listo para usar!

La pantalla está completamente implementada y lista para ser navegada. Solo necesitas agregar un botón o elemento de menú que navegue usando:

```dart
Navigator.pushNamed(context, Rutes.misEstadisticasAsistencia);
```

---

**Nota**: La pantalla usa `HttpService()` que maneja automáticamente la autenticación y los headers necesarios para las peticiones al backend.

# 🚀 Guía: Desplegar Flutter Web en Vercel

## 📋 Pasos para el Deployment

### Paso 1: Preparar el código para web
Algunas dependencias nativas no funcionan en web. Necesitas hacer estos ajustes en tu código:

#### En `lib/main.dart` y otros archivos:
```dart
import 'dart:io' show Platform;

// Envuelve código específico de plataformas así:
if (!kIsWeb) {
  // Código solo para Android/iOS
  await Permission.camera.request();
}
```

#### Librerías a reemplazar o ajustar:

| Librería | Problema | Solución |
|----------|----------|----------|
| `qr_code_scanner_plus` | No funciona en web | ✅ Mantener para mobile, hacer condicional para web |
| `permission_handler` | No necesaria en web | ✅ Hacer condicional (solo mobile) |
| `open_file` | No funciona en web | ✅ Reemplazar por `url_launcher` |

### Paso 2: Verificar compatibilidad localmente

```bash
# Prueba la compilación web localmente
flutter clean
flutter pub get
flutter build web --web-renderer html --release
```

Si hay errores relacionados con plugins nativos:
1. Abre el archivo que da error
2. Envuelve el código nativo en `if (Platform.isAndroid || Platform.isIOS) { ... }`

### Paso 3: Subir a GitHub

```bash
# Inicializar Git si no existe
git init
git add .
git commit -m "Preparar para web en Vercel"
git branch -M main
git remote add origin <tu-repo-url>
git push -u origin main
```

### Paso 4: Desplegar en Vercel

**Opción A: Desde la CLI (recomendado para Flutter)**

```bash
# Instalar Vercel CLI
npm install -g vercel

# Deployar
vercel
```

**Opción B: Desde el Dashboard de Vercel**

1. Ve a [vercel.com](https://vercel.com)
2. Inicia sesión
3. Click en "New Project"
4. Selecciona tu repositorio de GitHub
5. Vercel detectará automáticamente la configuración del `vercel.json`
6. Click en "Deploy"

## ⚙️ Configuración de Vercel

El archivo `vercel.json` ya está configurado con:
- **Build command**: `flutter build web --web-renderer html --release`
- **Output directory**: `build/web`
- **Rewrites**: Todas las rutas van a `index.html` (para routing)

## 🔧 Cambios necesarios en el código

### 1. **Agregar condicionales para web** en tus servicios:

En `lib/auth/auth_service.dart`:
```dart
import 'package:flutter/foundation.dart' show kIsWeb;

class AuthService {
  Future<void> requestPermissions() async {
    if (!kIsWeb) {
      // Código específico de Android/iOS
      // await Permission.camera.request();
    }
  }
}
```

### 2. **Reemplazar/ajustar plugins nativos**:

En `lib/screens/` o donde uses `qr_code_scanner_plus`:
```dart
if (kIsWeb) {
  // Usar qr_flutter para capturar/mostrar QR
  QrImageView(data: 'datos');
} else {
  // Usar qr_code_scanner_plus para escanear
  // QRViewScanner(...)
}
```

## 📝 Checklist final

- [ ] Ejecutar `flutter build web --release` sin errores
- [ ] Verificar que la app funciona en `localhost` (no es necesario pero recomendado)
- [ ] Código en GitHub
- [ ] Vercel.json configurado ✅
- [ ] Vercel CLI instalado o dashboard listo
- [ ] Deploy completado

## ❓ Troubleshooting

**Error "Cannot find Platform"**
→ Usa `import 'package:flutter/foundation.dart' show kIsWeb;`

**Mi app en web se ve pequeña**
→ Verifica `web/index.html` que tenga viewport correcta

**Errores de CORS**
→ Usa APIs que permitan requests desde web o configura CORS en tu backend

**Build muy lento en Vercel**
→ Normal, Flutter compila a JS. Reduce dependencias si es posible.

## 📚 Recursos útiles

- [Docs Flutter Web](https://docs.flutter.dev/platform-integration/web)
- [Vercel Docs](https://vercel.com/docs)
- [Debugging Flutter Web](https://docs.flutter.dev/testing/debugging)

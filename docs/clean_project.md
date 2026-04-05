## Instrucciones para limpiar el proyecto y resolver el error de compilación

Ejecuta los siguientes comandos en orden:

1. **Limpia la caché de Flutter**:
   ```bash
   flutter clean
   ```

2. **Elimina la carpeta .gradle** (esto forzará a Gradle a reconstruir su caché):
   ```bash
   # En Windows
   cd android
   rmdir /s /q .gradle
   cd ..
   ```

3. **Actualiza las dependencias**:
   ```bash
   flutter pub get
   ```

4. **Intenta compilar nuevamente**:
   ```bash
   flutter build apk --release
   ```

Si el problema persiste, intenta con estos pasos adicionales:

5. **Invalidar caché y reiniciar** (si estás usando Android Studio):
   - Ve a File > Invalidate Caches / Restart

6. **Actualiza Gradle** modificando el archivo `android/gradle/wrapper/gradle-wrapper.properties`:
   ```
   distributionUrl=https\://services.gradle.org/distributions/gradle-7.5-all.zip
   ```
   (Asegúrate de usar una versión compatible con tu configuración)

7. **Compila con información detallada** para identificar mejor el problema:
   ```bash
   flutter build apk --verbose
   ```
</qodoArtifact>

### Paso 2: Actualizar la configuración de Gradle
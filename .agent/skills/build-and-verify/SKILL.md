---
name: build-and-verify
description: Verifica dependencias, análisis estático de Dart y pruebas antes de entregar cualquier avance en beyblade_stats.
---

Al finalizar cualquier creación o modificación de código:
1. Si se modificó `pubspec.yaml`, ejecuta `flutter pub get`.
2. Ejecuta `dart analyze` en la terminal y confirma que el resultado sea "No issues found!".
3. Si existen pruebas en `test/`, ejecuta `flutter test`.
4. Entrega un resumen breve de los archivos creados/modificados y cómo probar la pantalla en el emulador o celular.
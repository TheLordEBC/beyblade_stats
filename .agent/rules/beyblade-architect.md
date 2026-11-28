# Reglas de Arquitectura y Dominio - beyblade_stats

## Stack Obligatorio
- Framework: Flutter (Material 3, modo oscuro por defecto, acentos en azul eléctrico / naranja neón).
- Gestión de estado: `flutter_riverpod` (`Notifier` / `AsyncNotifier`). Prohibido usar `setState` para lógica de datos.
- Base de datos local: `sqflite` con capa de repositorio aislada (nunca escribir SQL en la interfaz).

## Reglas del Dominio Beyblade
- Tipos válidos: Ataque (Attack), Defensa (Defense), Resistencia (Stamina), Equilibrio (Balance).
- Cada Beyblade debe almacenar: nombre, tipo, piezas (opcionales pero estructuradas), notas, victorias, derrotas y empates.
- El marcador del Estadio debe permitir sumar puntos rápidamente por tipo de victoria (+1 Spin, +2 Over/Burst, +3 Xtreme) con botón de "Deshacer último punto" y vibración háptica (`HapticFeedback`).

## Calidad y Git
1. Estructura obligatoria en `lib/`: `models/`, `data/database/`, `providers/`, `ui/screens/`, `ui/widgets/`.
2. Tipado estricto: cero `dynamic`. Modelos inmutables con `toMap()`, `fromMap()` y `copyWith()`.
3. No ejecutes comandos `flutter pub get` ni `flutter run` en segundo plano; crea los archivos y pídeme que yo ejecute los comandos en mi terminal.
4. Realiza un `git commit` local en español al terminar cada módulo verificado.>
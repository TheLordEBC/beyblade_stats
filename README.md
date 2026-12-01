# Beyblade Stats

Aplicación móvil desarrollada en **Flutter** para la gestión competitiva de colecciones, registro de combates en tiempo real y análisis estadístico detallado de **Beyblade X**.

Diseñada con **Material 3** en modo oscuro profundo (`#0B0E14`), acentos en azul eléctrico y naranja neón, respuesta háptica en acciones de combate y arquitectura reactiva con almacenamiento 100% local en SQLite.

---

## Características Principales

- **Estadio de Combate (2P y 3P)**:
  - Pantalla de inicio enfocada en partidas rápidas con meta de puntos configurable (`3P`, `4P`, **`5P` por defecto**, `7P`).
  - Modo clásico **2 Jugadores (`2J`)** y modo **3 Jugadores (`3J`)**.
  - Botones táctiles amplios con vibración háptica (`HapticFeedback`) para los 4 finales oficiales de Beyblade X:
    - **Spin Finish (`+1`)**
    - **Over Finish (`+2`)**
    - **Burst Finish (`+2`)**
    - **Xtreme Finish (`+3`)**
  - Selectores visuales de Avatar / Bestia Bit, botón compacto de **Intercambiar lados / Rotar posiciones**, botón **Deshacer último punto**, **Reiniciar marcador** y diálogo automático de victoria al alcanzar la meta.

- **Garaje de Beyblade X**:
  - Generación automática del nombre oficial en mayúsculas con nomenclatura estándar (`BLADE RATCHETBIT`, ej. `DRANSWORD 7-55T`).
  - Soporte para líneas oficiales (**BX**, **UX**, **CX**), **Sentido de Giro** (`Derecha (R)` / `Izquierda (L)`), separación de **Tipo de Lámina** y **Tipo de Punta** (sincronizados por defecto con opción de ajuste manual), paleta de 19 colores (clásicos y neón de alto contraste) y fotografía local desde cámara o galería.
  - Captura híbrida de estadísticas (`0–100`) mediante **Slider + botones `-`/`+` + teclado numérico** para Lámina (Ataque, Defensa, Resistencia), Trinquete (formateo automático `X-XX` con cálculo automático de Altura) y Piñón (Ataque, Defensa, Resistencia, Propulsión/Dash y Explosión/Burst).
  - Buscador instantáneo en mayúsculas y filtros por tipo con iconos oficiales en transparencia real.

- **Perfil Individual del Beyblade**:
  - Vista de detalle en modo lectura al tocar cualquier tarjeta del Garaje o del Podio, con botón de edición directa en el encabezado.
  - Desglose de rendimiento real: batallas ganadas/jugadas, porcentaje de **Win Rate** y contadores acumulados de **Spin**, **Over**, **Burst** y **Xtreme Finish**.
  - Historial propio del Beyblade con resaltado dorado y etiqueta **`VICTORIA PERFECTA`** cuando gana dejando a su(s) rival(es) en `0` puntos.

- **Ranking e Historial**:
  - **Podio Olímpico Escalonado (Top 3)**: 1º Oro (centro), 2º Plata (izquierda) y 3º Bronce (derecha), ordenable por **Mejor Win Rate**, **Más Ataque**, **Más Defensa** y **Más Resistencia**, con acceso directo al perfil de cada Beyblade.
  - **Líderes por Tipo de Finish (Top Finishes)**: cuadrícula `2x2` en tiempo real (**Top Spin**, **Top Over**, **Top Burst**, **Top Xtreme**) con texto en movimiento continuo (*marquee*) para nombres largos o empates y ventana modal **Top 10** al tocar cada tarjeta.
  - **Historial Agrupado por Días**: secciones colapsables (`ExpansionTile`) con únicamente el día actual desplegado por defecto, resaltado uniforme para ganadores, dorado en **Victoria Perfecta** y recálculo transaccional automático de estadísticas al eliminar cualquier batalla.

- **Comparador Head-to-Head**:
  - Doble modo: **Estadio** (activo por defecto y sincronizado en tiempo real con los combatientes actuales del Estadio; se restablece al entrar a la pestaña) y **Libre** (para comparar cualquier par del Garaje).
  - Tarjeta interactiva de **Enfrentamiento Directo (Head-to-Head)** con porcentaje de Win Rate entre ambos y ventana modal con el listado completo de sus combates y finishes.
  - Barras comparativas cara a cara en Ataque Total, Defensa Total, Resistencia Total, Altura del Trinquete, Propulsión (Dash), Explosión (Burst) y Win Rate General.

- **Respaldos Portables JSON con Imágenes**:
  - Exportación completa de la base de datos (`beyblades`, `battles` y sus finishes) junto con las fotografías personalizadas codificadas en **Base64** (`imageBase64` + `imageExt`), listas para compartir por WhatsApp, Google Drive o correo.
  - Importación validada con diálogo de confirmación y reconstrucción automática de las imágenes en almacenamiento persistente (`beyblade_images/`), manteniendo compatibilidad con respaldos antiguos sin imágenes.

---

## Stack Tecnológico y Dependencias

| Tecnología / Paquete | Versión (`pubspec.yaml`) | Propósito en el proyecto |
| :--- | :--- | :--- |
| **Flutter SDK** | Material 3 (`sdk: flutter`) | Framework UI multiplataforma con modo oscuro y diseño responsivo. |
| **Dart SDK** | `^3.9.2` | Lenguaje con tipado estricto (cero `dynamic`), modelos inmutables y `dart:convert` (`base64Encode` / `base64Decode`). |
| **`flutter_riverpod`** | `^2.6.1` | Gestión de estado reactiva (`Notifier`, `AsyncNotifier`, `Provider`). |
| **`sqflite`** | `^2.4.1` | Base de datos relacional SQLite local con migraciones automáticas (`v1`–`v7`) y transacciones seguras. |
| **`path`** | `^1.9.0` | Construcción multiplataforma de rutas para SQLite y archivos de respaldo. |
| **`intl`** | `^0.20.2` | Formateo de fechas y marcas de tiempo en el historial y nombres de archivos de respaldo. |
| **`image_picker`** | `^1.2.2` | Captura y selección de fotografías personalizadas (Avatar / Bestia Bit) desde cámara o galería. |
| **`path_provider`** | `^2.1.5` | Acceso a directorios temporales (exportación) y persistentes de documentos (`beyblade_images/`). |
| **`share_plus`** | `^10.1.4` | Compartición nativa del archivo `.json` de respaldo hacia otras apps del dispositivo. |
| **`file_picker`** | `^8.1.7` | Selección de archivos `.json` desde el almacenamiento local para restaurar respaldos. |
| **`cupertino_icons`** | `^1.0.8` | Conjunto complementario de iconos del sistema. |
| **`flutter_lints`** *(dev)* | `^5.0.0` | Reglas de análisis estático y buenas prácticas de Dart/Flutter. |
| **`flutter_launcher_icons`** *(dev)* | `^0.14.3` | Generación del ícono de lanzador de la app en Android e iOS desde `assets/icons/app_icon.png`. |

---

## Arquitectura y Estructura del Proyecto

El proyecto sigue una separación clara entre modelos inmutables, capa de persistencia SQLite aislada, lógica de estado en Riverpod, servicios auxiliares y presentación en Flutter:

```text
lib/
├── main.dart                               # Punto de entrada, ProviderScope y NavigationBar (Estadio, Garaje, Comparar, Ranking)
├── models/
│   ├── beyblade.dart                       # Enums (BeybladeType, BeybladeLine, SpinDirection) y modelo inmutable Beyblade
│   └── battle_record.dart                  # Modelo BattleRecord (2P/3P) y PlayerFinishBreakdown por jugador
├── data/
│   └── database/
│       └── database_helper.dart            # Singleton SQLite (beyblade_stats.db v7), CRUD, migraciones y recálculo transaccional
├── providers/
│   └── beyblade_providers.dart             # AsyncNotifiers de Garaje/Historial, filtros, Top Finishes y BackupService provider
├── services/
│   └── backup_service.dart                 # Exportación e importación JSON con validación estricta e imágenes en Base64
└── ui/
    ├── theme/
    │   └── app_theme.dart                  # Tema oscuro Material 3, paleta de 19 colores, UpperCaseTextFormatter y RatchetFormatter
    ├── screens/
    │   ├── stadium_screen.dart             # Marcador en vivo (2P/3P), selectores de Bestia Bit, finishes y diálogo de victoria
    │   ├── garage_screen.dart              # Lista filtrable, modal de registro/edición híbrido y menú de Respaldos JSON
    │   ├── beyblade_detail_screen.dart     # Perfil individual del Beyblade, contadores de finishes e historial propio
    │   ├── compare_screen.dart             # Comparador Estadio/Libre, barras enfrentadas y modal de combates Head-to-Head
    │   └── history_screen.dart             # Pestaña Ranking: Podio Olímpico Top 3, Top Finishes (modal Top 10) e historial por día
    └── widgets/
        ├── beyblade_card.dart              # Tarjeta de Garaje con avatar, badges (línea, giro, tipo), piezas y Win Rate
        ├── type_icon.dart                  # Widget centralizado para iconos oficiales PNG (attack, defense, stamina, balance)
        └── auto_scroll_marquee_text.dart   # Texto con desplazamiento horizontal automático continuo para nombres largos/empates
```

---

## Guía de Uso (Manual Rápido)

### 1. Estadio (Pestaña inicial)
1. En la barra superior puedes alternar entre **2 Jugadores (`2J`)** y **3 Jugadores (`3J`)**, intercambiar/rotar posiciones con el botón de flechas y elegir la meta de puntos (`3P`, `4P`, `5P`, `7P`).
2. Toca la tarjeta de cada Blader para abrir el selector visual de **Bestias Bit** y elegir su Beyblade.
3. Durante la partida, pulsa los botones grandes de cada panel para sumar puntos: **`+1 Spin`**, **`+2 Over`**, **`+2 Burst`** o **`+3 Xtreme`**.
4. Si cometes un error, usa **Deshacer**; para empezar de cero, usa **Reiniciar**. Al llegar a la meta se abrirá el diálogo de victoria para pulsar **Guardar Batalla** y actualizar automáticamente el Ranking y las estadísticas.

### 2. Garaje
1. Pulsa **`+ Nuevo Bey`** para abrir el formulario de registro.
2. Opcionalmente elige una fotografía desde **Galería** o **Cámara**, selecciona su color principal, línea (`BX`, `UX`, `CX`) y sentido de giro (`Derecha` / `Izquierda`).
3. Completa las secciones **1. Lámina (Blade)**, **2. Trinquete (Ratchet)** (al escribir dígitos como `755` se formatea automáticamente a `7-55` y actualiza la altura a `55`) y **3. Piñón / Punta (Bit)**. Ajusta cada estadística con el slider, los botones `-`/`+` o escribiendo el valor directamente.
4. Verifica el nombre oficial generado automáticamente en la parte inferior (ej. `DRANSWORD 7-55T`) y pulsa **Registrar en Garaje**.
5. Toca cualquier tarjeta para abrir el **Perfil del Beyblade** en modo lectura; desde ahí puedes consultar su desglose de finishes, su historial propio o pulsar el ícono de lápiz para editarlo.

### 3. Comparar
1. Al tocar la pestaña **Comparar**, inicia automáticamente en modo **Estadio**, mostrando frente a frente los dos Beyblades actualmente seleccionados en el Estadio.
2. Si deseas comparar otros Beyblades sin afectar el Estadio, selecciona cualquiera en los desplegables o cambia manualmente al modo **Libre**. Puedes volver al modo **Estadio** en cualquier momento para resincronizar.
3. Toca la tarjeta **Enfrentamiento Directo (Head-to-Head)** para abrir el historial detallado de todos los combates disputados entre esos dos Beyblades.

### 4. Ranking (Pestaña con ícono de Corona)
1. Explora el **Podio Olímpico Top 3** filtrando por **Mejor Win Rate**, **Más Ataque**, **Más Defensa** o **Más Resistencia**. Toca cualquiera de las 3 tarjetas del podio para abrir el perfil de ese Beyblade.
2. Consulta la cuadrícula **Líderes por Tipo de Finish** (`Top Spin`, `Top Over`, `Top Burst`, `Top Xtreme`) y toca cualquier tarjeta para abrir su ventana modal **Top 10**.
3. Revisa el **Historial de Batallas por Día** (solo el día actual inicia abierto; los días anteriores se despliegan al tocarlos). Al eliminar una batalla con el ícono de papelera, las victorias, derrotas y finishes se recalculan automáticamente.

### 5. Exportar e Importar Respaldos (`.json`)
1. Ve a la pestaña **Garaje** y toca el ícono de respaldo (nube/backup) en la esquina superior derecha del `AppBar`.
2. **Exportar respaldo (`.json`)**: genera `beyblade_stats_backup_YYYYMMDD.json` con todos tus Beyblades, historial de batallas, finishes e imágenes personalizadas en Base64, y abre el menú nativo para guardarlo en Drive o enviarlo por WhatsApp/correo.
3. **Importar respaldo (`.json`)**: selecciona tu archivo `.json` guardado, revisa en el diálogo de confirmación cuántos Beyblades, fotos y batallas contiene, y pulsa **Restaurar** para reconstruir toda la colección e imágenes en una transacción segura.

---

## Instalación y Configuración Local

### Prerrequisitos
- **Flutter SDK** compatible con Dart `^3.9.2` (recomendado Flutter 3.35 o superior).
- **Android Studio** con Android SDK, Platform-Tools (`adb`) y un emulador Android o dispositivo físico con depuración USB habilitada.
- **Git** instalado en el sistema.

### Pasos de instalación
1. Clona el repositorio en tu equipo:
   ```bash
   git clone <URL_DEL_REPOSITORIO> beyblade_stats
   cd beyblade_stats
   ```
2. Descarga todas las dependencias definidas en `pubspec.yaml`:
   ```bash
   flutter pub get
   ```
3. *(Opcional)* Si modificaste `assets/icons/app_icon.png`, regenera los iconos nativos:
   ```bash
   dart run flutter_launcher_icons
   ```
4. Conecta tu dispositivo Android o inicia un emulador y ejecuta la aplicación:
   ```bash
   flutter run
   ```

---

## Comandos Útiles (Desarrollo, Análisis y Compilación APK)

```bash
# 1. Instalar o actualizar dependencias
flutter pub get

# 2. Verificar análisis estático de Dart (debe devolver "No issues found!")
dart analyze

# 3. Ejecutar pruebas unitarias y de widgets
flutter test

# 4. Limpiar compilaciones previas (recomendado tras modificar assets o plugins)
flutter clean && flutter pub get

# 5. Ejecutar en emulador o teléfono conectado
flutter run

# 6. Compilar APK de producción (Release) para instalar en Android
flutter build apk --release
# El APK generado se guarda en: build/app/outputs/flutter-apk/app-release.apk

# 7. Flujo básico de Git para guardar avances
git status
git add .
git commit -m "feat: descripción clara del módulo verificado"
git push
```

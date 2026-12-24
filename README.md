# Beyblade Stats

Aplicación móvil desarrollada en **Flutter** para el seguimiento competitivo de batallas, gestión de colecciones, estadísticas detalladas y torneos de **Beyblade X**.

Diseñada con **Material 3** en modo oscuro profundo (`#0B0E14`), acentos en azul eléctrico y naranja neón, respuesta háptica en acciones de combate y arquitectura reactiva con almacenamiento 100% local en SQLite.

---

## Características Principales

### Estadio de Combate (2J y 3J)
- **Cabecera limpia y compacta**: Logo de la app junto al selector de modo **`2J` / `3J`**, botón contextual (intercambiar lados en 2J o configurar equipos en 3J) y selector rápido de meta de puntos (`3P`, `4P`, `5P`, `7P`).
- **Modo 2 Jugadores (`2J` • 1v1)**:
  - Meta seleccionada por defecto en **`5P`** (se restablece automáticamente a `5P` al volver desde `3J`, con posibilidad de cambiarla manualmente a `3P`, `4P`, `5P` o `7P`).
  - Selectores superiores con **mini-medallas de logros** en el extremo derecho para los campeones actuales de cada tipo de finish (Spin, Over, Burst, Xtreme).
  - Jerarquía centrada con nombre del Blade arriba (`AutoScrollMarqueeText`) y piezas secundarias (`Ratchet • Bit`) abajo.
  - Botones táctiles amplios con vibración háptica (`HapticFeedback`) para los 4 finales oficiales: **Spin (`+1`)**, **Over (`+2`)**, **Burst (`+2`)** y **Xtreme (`+3`)**, además de **Deshacer**, **Reiniciar** e **Intercambiar lados**.
- **Modo 3 Jugadores (`3J` • Deck 3v3v3)**:
  - **Meta por defecto de `7P`** al cambiar a modo `3J` o al iniciar una partida desde la configuración (manteniendo `3P`, `4P`, `5P` y `7P` disponibles).
  - **Modal de Configuración Pre-Partida 3J**: Inicia con espacios vacíos, slots progresivos de **1 a 4 Beyblades por jugador** (validando que los 3 jugadores tengan la misma cantidad), **sin duplicados globales** entre jugadores, nombres editables por jugador y botón **Aleatorio** general para rellenar los 3 equipos al instante.
  - **Colores fijos por jugador**: **Verde (`#22C55E`)** para Jugador 1, **Azul (`#3B82F6`)** para Jugador 2 y **Rojo (`#EF4444`)** para Jugador 3 en el borde de la columna, el nombre y el marcador, reservando el color dinámico propio de cada Beyblade exclusivamente para su recuadro activo.
  - **Carrusel de Beyblade activo**: Muestra un único cuadro grande del Beyblade en turno; cuando el mazo tiene 2, 3 o 4 Beyblades, permite cambiar tocando directamente la imagen del Beyblade (navegación circular) o usando las flechas `< >` con indicadores de puntos debajo.
  - **Registro de 1 sola partida completa al alcanzar la meta (Regla de Equipo — Opción A)**: Durante la partida cada finish se acumula asociado al Beyblade activo; al llegar a la meta se guarda un único registro en el historial con la meta, los 3 jugadores, sus puntajes finales reales y sus mazos completos. Todos los Beyblades del equipo ganador suman **+1 Victoria**, todos los de los 2 equipos perdedores suman **+1 Derrota**, cada finish individual se acredita únicamente al Beyblade específico que lo consiguió y solo cuenta como **Victoria Perfecta (`#FFD700`)** si el ganador deja a ambos equipos rivales en `0 pts`.

### Garaje y Perfil Individual
- **Registro y edición con nomenclatura oficial**: Generación automática del nombre (`BLADE RATCHETBIT`), líneas **BX / UX / CX**, **Sentido de Giro** (`R` / `L`) y fotografía local desde cámara o galería.
- **Selector maestro de "Tipo de Bey"**: Sincroniza por defecto el **Tipo de Lámina (`bladeType`)** y el **Tipo de Punta (`bitType`)**, permitiendo editarlos luego de forma independiente y guardando los 3 tipos por separado en SQLite para combos híbridos.
- **Paleta de colores ampliada y organizada por familias cromáticas**: 21 tonos agrupados en secuencia visual continua (**Rojos/Rosas → Naranjas/Amarillos/Ámbar → Verdes/Azul Verdoso → Azules/Cian → Morados/Violetas → Blanco Hielo**), eliminando tonos negros/carbón y manteniendo compatibilidad segura con Beyblades guardados previamente.
- **Filtros con contador dinámico**: Buscador instantáneo en mayúsculas y chips de filtro con conteo en vivo (`Todos (N)`, `Ataque (N)`, `Defensa (N)`, `Resistencia (N)`, `Equilibrio (N)`).
- **Vista ampliada de imagen**: Al tocar la imagen del Beyblade en las tarjetas del Garaje o en su perfil se abre un diálogo con fondo oscuro semitransparente e `InteractiveViewer` (`BoxFit.contain`) para hacer zoom y ver el nombre del Beyblade.
- **Navegación con swipe horizontal entre perfiles**: Al abrir un Beyblade desde el Garaje, puedes deslizar a la izquierda o derecha (`PageView.builder`) para pasar directamente al perfil anterior o siguiente de la lista filtrada sin botones adicionales, manteniendo el botón de **Editar** sincronizado con el perfil visible.
- **Perfil Individual con historial compacto y modal filtrable**: Desglose de Win Rate y contadores de finishes (íconos unificados con el Estadio), resumen de las últimas 4 batallas y botón **"Ver historial completo (N)"** que abre un `ModalBottomSheet` con filtros rápidos (**Todas**, **Victorias**, **Derrotas** y **Perfectas**), resaltando en **Dorado (`#FFD700`)** las victorias perfectas y sus finishes.

### Comparador (Head-to-Head)
- **Doble modo (`Estadio` vs `Libre`)**: Se inicia sincronizado en tiempo real con los Beyblades del Estadio (y se restablece al modo `Estadio` al volver a la pestaña) o permite comparar manualmente cualquier par del Garaje en modo `Libre`.
- **Desglose preciso de piezas híbridas**: Muestra el tipo general (`type`) en el encabezado y los íconos/colores independientes de `bladeType` y `bitType` en las filas de piezas.
- **Enfrentamiento Directo 1v1 (excluyendo 3J)**: Tanto las estadísticas Head-to-Head como el modal **Ver combates** filtran exclusivamente batallas 1v1 (`modo 2J`) para preservar la integridad estadística del duelo directo, con resaltado dorado en victorias perfectas.
- **Vista ampliada de imagen**: Toca la imagen de cualquiera de los dos Beyblades comparados para inspeccionarla en grande con zoom.
- **Comparativa cara a cara**: Barras enfrentadas en Ataque Total, Defensa Total, Resistencia Total, Altura del Trinquete, Propulsión (Dash), Explosión (Burst) y Win Rate General.

### Ranking e Historial
- **Podio Olímpico (Top 3) con imágenes protagonistas**: Tarjetas escalonadas (`#2` Plata, `#1` Oro más alta y ancha, `#3` Bronce) con la imagen limpia del Beyblade en grande (`BoxFit.contain`, sin marco ni fondo de color) como protagonista central, ordenable por **Mejor Win Rate**, **Victorias Perfectas**, **Más Ataque**, **Más Defensa** y **Más Resistencia**, con acceso directo al perfil al tocar cada tarjeta.
- **Líderes por Tipo de Finish (`TOP SPIN`, `TOP OVER`, `TOP BURST`, `TOP XTREME`)**:
  - Tarjetas compactas de altura uniforme con imagen limpia a la izquierda, nombre corto del Blade y contador a la derecha.
  - **Rotación automática suave en empates**: Cuando hay 2 o más Beyblades empatados en 1º lugar, cada tarjeta rota automáticamente cada 3 segundos con `AnimatedSwitcher` (`FadeTransition`) mostrando la imagen, el nombre corto y un badge compacto `1/N`.
  - **ModalBottomSheet Top 10**: Al tocar cualquier tarjeta se abre el ranking `#1` al `#10` de esa categoría con imagen limpia de cada Beyblade, nombre completo, total acumulado y mini barra de progreso relativa al `#1`.
- **Historial Agrupado Temporalmente**:
  - Organizado en 5 categorías principales (mostrando solo las que tengan batallas): **Hoy** (abierta por defecto), **Ayer**, **Este mes** (sub-agrupada en acordeones colapsables por día), **Este año** (sub-agrupada en acordeones colapsables por mes) y **Años anteriores**.
  - **Tarjetas 3J enriquecidas**: Muestran la hora, badge de meta (`3J • Meta 7P`), jugador ganador (dorado en Victoria Perfecta) y 3 columnas con color fijo (Verde/Azul/Rojo), puntaje final real y lista vertical de los Beyblades de cada equipo.

### Respaldos Portables JSON con Imágenes
- Exportación completa (`beyblades`, `battles`, equipos 3J, finishes e imágenes personalizadas en **Base64**) lista para compartir por WhatsApp, Drive o correo.
- Importación validada con confirmación, reconstrucción automática de imágenes en `beyblade_images/` y retrocompatibilidad con respaldos anteriores.

---

## Stack Tecnológico y Dependencias

| Tecnología / Paquete | Versión (`pubspec.yaml`) | Propósito en el proyecto |
| :--- | :--- | :--- |
| **Flutter SDK** | Material 3 (`sdk: flutter`) | Framework UI multiplataforma con modo oscuro y diseño responsivo. |
| **Dart SDK** | `^3.9.2` | Lenguaje con tipado estricto (cero `dynamic`), modelos inmutables y `dart:convert` (`base64Encode` / `base64Decode`). |
| **`flutter_riverpod`** | `^2.6.1` | Gestión de estado reactiva (`Notifier`, `AsyncNotifier`, `Provider`). |
| **`sqflite`** | `^2.4.1` | Base de datos relacional SQLite local con migraciones automáticas (`v1`–`v9`) y transacciones seguras. |
| **`path`** | `^1.9.0` | Construcción multiplataforma de rutas para SQLite y archivos de respaldo. |
| **`intl`** | `^0.20.2` | Formateo de fechas, horas y nombres de archivos de respaldo. |
| **`image_picker`** | `^1.2.2` | Captura y selección de fotografías personalizadas (Avatar / Bestia Bit) desde cámara o galería. |
| **`path_provider`** | `^2.1.5` | Acceso a directorios temporales (exportación) y persistentes de documentos (`beyblade_images/`). |
| **`share_plus`** | `^10.1.4` | Compartición nativa del archivo `.json` de respaldo hacia otras apps del dispositivo. |
| **`file_picker`** | `^8.1.7` | Selección de archivos `.json` desde el almacenamiento local para restaurar respaldos. |
| **`cupertino_icons`** | `^1.0.8` | Conjunto complementario de iconos del sistema. |
| **`flutter_lints`** *(dev)* | `^5.0.0` | Reglas de análisis estático y buenas prácticas de Dart/Flutter. |
| **`flutter_launcher_icons`** *(dev)* | `^0.14.3` | Generación del ícono de lanzador de la app en Android e iOS desde `assets/icons/app_icon.png`. |

---

## Arquitectura y Estructura del Proyecto

El proyecto separa modelos inmutables, persistencia SQLite, estado en Riverpod, servicios y presentación en Flutter:

```text
lib/
├── main.dart                               # Punto de entrada, ProviderScope y NavigationBar (Estadio, Garaje, Comparar, Ranking)
├── models/
│   ├── beyblade.dart                       # Enums (BeybladeType, BeybladeLine, SpinDirection) y modelo Beyblade (type, bladeType, bitType)
│   └── battle_record.dart                  # Modelo BattleRecord (2J/3J, equipos, meta, finishes individuales) y PlayerFinishBreakdown
├── data/
│   └── database/
│       └── database_helper.dart            # Singleton SQLite (beyblade_stats.db v9), CRUD, migraciones y recálculo por equipo (Opción A)
├── providers/
│   └── beyblade_providers.dart             # AsyncNotifiers de Garaje/Historial, filtros, Top Finishes y BackupService provider
├── services/
│   └── backup_service.dart                 # Exportación e importación JSON (v9) con validación estricta e imágenes en Base64
└── ui/
    ├── theme/
    │   └── app_theme.dart                  # Tema oscuro Material 3, paleta cromática de 21 colores, UpperCaseTextFormatter y RatchetFormatter
    ├── screens/
    │   ├── stadium_screen.dart             # Marcador 2J/3J (Deck 3v3v3), modal de precarga 3J, carrusel de Beys y medallas de campeones
    │   ├── garage_screen.dart              # Lista filtrable con contadores, modal crear/editar con Tipo maestro y menú de Respaldos JSON
    │   ├── beyblade_detail_screen.dart     # Perfil individual con PageView horizontal, zoom de imagen y modal de historial con filtros
    │   ├── compare_screen.dart             # Comparador Estadio/Libre, H2H exclusivo 1v1 (sin 3J), barras enfrentadas y zoom de imagen
    │   └── history_screen.dart             # Pestaña Ranking: Podio Olímpico limpio, Top Finishes rotativos (Top 10) e historial temporal anidado
    └── widgets/
        ├── beyblade_card.dart              # Tarjeta de Garaje con avatar interactivo (zoom), badges (línea, giro, tipo) y Win Rate
        ├── beyblade_image_dialog.dart      # Diálogo reutilizable de vista ampliada con InteractiveViewer y nombre del Beyblade
        ├── type_icon.dart                  # Widget centralizado para iconos oficiales PNG (attack, defense, stamina, balance)
        └── auto_scroll_marquee_text.dart   # Desplazamiento horizontal automático continuo para texto y widgets compuestos
```

---

## Instalación y Configuración Local

### Prerrequisitos
- **Flutter SDK** compatible con Dart `^3.9.2` (recomendado Flutter 3.35 o superior).
- **Android Studio** con Android SDK, Platform-Tools (`adb`) y un emulador Android o dispositivo físico con depuración USB habilitada.
- **Git** instalado en el sistema.

### Pasos de instalación
1. Clona el repositorio en tu equipo:
   ```bash
   git clone https://github.com/TheLordEBC/beyblade_stats.git beyblade_stats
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

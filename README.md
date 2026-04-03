# EvilFinance

Control financiero personal sin límites. App Flutter local-first para Android, iOS, Web y Desktop.

---

## Índice
1. [Requisitos](#requisitos)
2. [Instalación](#instalación)
3. [Ejecutar en local](#ejecutar-en-local)
4. [Compilar y publicar](#compilar-y-publicar)
5. [Autenticación](#autenticación)
6. [PIN de pantalla](#pin-de-pantalla)
7. [Persistencia de datos](#persistencia-de-datos)
8. [Informes](#informes)
9. [Estructura del proyecto](#estructura-del-proyecto)
10. [Notas técnicas](#notas-técnicas)

---

## Requisitos

| Herramienta | Versión mínima |
|-------------|---------------|
| Flutter SDK | 3.5.0 |
| Dart SDK    | 3.5.0 |
| Android SDK | API 21+ (Android 5) |
| Chrome      | Cualquier versión moderna |
| Xcode       | 15+ (iOS) |

---

## Instalación

```bash
# 1. Clonar el repositorio
git clone <repo-url>
cd neon_finance

# 2. Instalar dependencias
flutter pub get

# 3. Verificar entorno
flutter doctor
```

---

## Ejecutar en local

### Web (recomendado para desarrollo rápido)

```bash
flutter run -d chrome
```

La app abrirá en Chrome. La base de datos SQLite persiste entre recargas gracias a IndexedDB.

### Android

```bash
flutter run -d android
```

### iOS

```bash
flutter run -d ios
```

### Desktop (Windows / Linux / macOS)

```bash
flutter run -d windows   # o linux / macos
```

---

## Compilar y publicar

### Web

```bash
flutter build web --release
# Salida en build/web/ — servir con cualquier servidor HTTP
```

Para probar localmente:
```bash
cd build/web && python3 -m http.server 8080
# Abrir http://localhost:8080
```

### Android APK

```bash
flutter build apk --release
# Salida: build/app/outputs/flutter-apk/app-release.apk
```

### Android App Bundle (Play Store)

```bash
flutter build appbundle --release
```

### iOS

```bash
flutter build ipa --release
```

---

## Autenticación

EvilFinance usa un sistema de **autenticación local** (sin servidor). Los datos del usuario se almacenan cifrados en `FlutterSecureStorage` del dispositivo.

### Primer acceso

Al abrir la app por primera vez se muestra el onboarding y la app se abre directamente **sin pedir contraseña**. La protección es opcional y se configura desde Ajustes.

### Crear cuenta (opcional)

1. Ir a **Ajustes → Cuenta → Perfil**
2. Introducir nombre y email (email opcional)
3. La cuenta queda guardada en el dispositivo

### Activar contraseña de inicio de sesión

1. **Ajustes → Cuenta → Contraseña de inicio de sesión**
2. Introducir nueva contraseña y confirmar
3. A partir de ese momento, al abrir la app se pedirá la contraseña

### Cambiar o eliminar contraseña

- **Ajustes → Cuenta → Contraseña de inicio de sesión**
- Introduce la contraseña actual + la nueva
- Si dejas la nueva **vacía**, se elimina la protección

### Cerrar sesión

- **Ajustes → Cuenta → Cerrar sesión**

### Resumen del flujo

```
Primera vez → onboarding → app abierta (sin contraseña)
Con contraseña activa → pantalla de login al abrir
Sin contraseña → acceso directo siempre
PIN de pantalla → bloqueo rápido independiente de la contraseña
```

---

## PIN de pantalla

El PIN es un **bloqueo de pantalla rápido**, independiente de la contraseña de login:

- Por defecto está **desactivado**
- Se configura en **Ajustes → Seguridad → PIN de acceso**
- 4-6 dígitos

Para activarlo:
1. **Ajustes → Seguridad → PIN de acceso** (activar switch)
2. Introducir y confirmar el PIN

Para desactivarlo:
1. Desactivar el switch "PIN de acceso" en Ajustes

---

## Persistencia de datos

### Móvil y Desktop

SQLite nativo. Los datos se guardan en el almacenamiento local del dispositivo y persisten entre reinicios.

### Web

SQLite vía `sqflite_common_ffi_web` usando **IndexedDB** del navegador. Los datos persisten entre recargas de página.

> Nota: Los datos web persisten por origen (dominio + puerto). Borrar datos del sitio en el navegador eliminará los datos.

### Qué se persiste

| Dato | Storage |
|------|---------|
| Transacciones | SQLite |
| Categorías | SQLite |
| Cuentas | SQLite |
| Presupuestos | SQLite |
| Objetivos de ahorro | SQLite |
| Inversiones | SQLite |
| Reglas automáticas | SQLite |
| Configuración app | SQLite |
| Perfil de usuario | SecureStorage |
| PIN de bloqueo | SecureStorage |
| Contraseña de login | SecureStorage (hash) |
| Estado de sesión | SecureStorage |
| Tono de color | SecureStorage |

---

## Informes

### Usar los informes

1. Abrir **Informes** desde el menú inferior
2. Seleccionar periodo: **Este mes / 3 meses / 6 meses / Año**
3. Los gráficos se actualizan automáticamente

### Tipos de informes disponibles

| Informe | Descripción |
|---------|-------------|
| Resumen | Ingresos, gastos y balance neto del periodo |
| Gastos por categoría | Gráfico de tarta con categorías reales |
| Evolución | Barras comparando ingresos vs gastos por mes |
| Top gastos | Los 3 movimientos de mayor importe |
| Informes rápidos | Accesos a periodos frecuentes (anual, trimestral, etc.) |

### Si los informes no cargan

Pulsar el botón **Reintentar** que aparece en pantalla. Si persiste, recargar la app.

---

## Estructura del proyecto

```
lib/
├── main.dart                        # Punto de entrada, init SQLite por plataforma
├── app.dart                         # EvilFinanceApp + filtro de tono de color
├── core/
│   ├── constants/                   # Colores, tamaños, strings
│   ├── providers/
│   │   ├── auth_providers.dart      # Auth local (registro/login/sesión/contraseña)
│   │   ├── database_providers.dart  # FutureProviders para cada entidad (con timeout)
│   │   ├── security_providers.dart  # PIN de bloqueo de pantalla
│   │   ├── theme_providers.dart     # Tono de color (hue shift)
│   │   └── sync_providers.dart      # Sincronización con backend (stub)
│   ├── router/
│   │   └── app_router.dart          # GoRouter con guards: onboarding → login → PIN → app
│   ├── services/
│   │   ├── notification_service.dart
│   │   └── sync_service.dart
│   ├── theme/
│   │   └── neon_theme.dart          # Tema oscuro + Material3
│   ├── utils/
│   │   ├── formatters.dart
│   │   └── icon_color_mapper.dart
│   └── widgets/
│       ├── evil_logo.dart           # Logo EvilFinance con cuernos (CustomPainter)
│       ├── neon_card.dart
│       ├── neon_drawer.dart
│       └── common_widgets.dart
├── data/
│   ├── database/
│   │   └── database_helper.dart     # SQLite singleton, schema completo, seed
│   ├── models/                      # Transaction, Category, Budget, SavingsGoal...
│   ├── repositories/                # CRUD por entidad (10 repos)
│   └── services/                    # CSV/PDF parser, categorización, deduplicación
└── features/
    ├── auth/screens/login_screen.dart   # Login + registro local
    ├── dashboard/                   # Balance, stats, gráficos, acciones rápidas
    ├── transactions/                # Lista + añadir/editar transacción
    ├── reports/                     # Informes con gráficos fl_chart
    ├── savings/                     # Objetivos de ahorro con progreso
    ├── investments/                 # Portfolio + operaciones
    ├── budgets/                     # Presupuestos mensuales por categoría
    ├── categories/                  # Categorías jerárquicas
    ├── rules/                       # Reglas de auto-categorización
    ├── notifications/               # Alertas calculadas (budget/goals)
    ├── calendar/                    # Transacciones recurrentes
    ├── accounts/                    # Cuentas bancarias/efectivo
    ├── imports/                     # Importación CSV/PDF paso a paso
    ├── settings/                    # Ajustes completos con cuenta y seguridad
    ├── security/                    # Pantalla de PIN de bloqueo
    ├── onboarding/                  # Bienvenida (primera vez)
    └── shell/                       # Bottom nav + drawer (scaffold principal)
```

---

## Notas técnicas

### SQLite en Web

Se usa `databaseFactoryFfiWebNoWebWorker` para evitar la complejidad de service workers. Ventajas:
- Compatible con todos los navegadores modernos sin configuración extra
- No requiere WASM servido por separado
- Datos persisten en IndexedDB del navegador

### Timeouts de base de datos

Todos los `FutureProvider` tienen un timeout de 15 segundos. Si la BD no responde, se muestra un estado de error con botón "Reintentar" en lugar de carga infinita.

### Seguridad

- Contraseña de login: hash simple almacenado en `FlutterSecureStorage`
- PIN de pantalla: texto plano en `FlutterSecureStorage` (aceptable para uso local)
- Para producción real con datos sensibles, se recomienda bcrypt o Argon2

### Logo y branding

El logo `EvilLogo` está dibujado en código con `CustomPainter` (`lib/core/widgets/evil_logo.dart`). Para actualizar los iconos de la app en las stores, reemplazar los archivos en:
- `web/icons/` (PWA)
- `android/app/src/main/res/mipmap-*/` (Android)
- `ios/Runner/Assets.xcassets/AppIcon.appiconset/` (iOS)

### Dependencias principales

| Paquete | Versión | Uso |
|---------|---------|-----|
| `flutter_riverpod` | ^2.5.1 | Estado reactivo |
| `go_router` | ^14.2.0 | Navegación declarativa |
| `sqflite` | ^2.3.3 | SQLite móvil/desktop |
| `sqflite_common_ffi_web` | ^0.4.3+1 | SQLite web (IndexedDB) |
| `flutter_secure_storage` | ^9.2.2 | PIN, contraseña, sesión |
| `fl_chart` | ^0.68.0 | Gráficos |
| `google_fonts` | ^6.2.1 | Tipografía |
| `local_auth` | ^2.2.0 | Biometría (stub) |
| `syncfusion_flutter_pdf` | ^33.1.45 | Extracción texto PDF |
| `csv` | ^6.0.0 | Importación CSV |

### Sincronización backend

El sistema de sync es un stub. Para activarlo:
1. Implementar el servidor en `/backend/`
2. En **Ajustes → Nube → URL del Servidor**, introducir la URL
3. Pulsar "Sincronizar ahora"

---

*EvilFinance — Control financiero sin límites*

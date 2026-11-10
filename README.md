# SafeDiary Clinical · Flutter

Aplicación Android para psicólogos de SafeDiary. Comparte cuentas y datos con
`safediary-platform`; los pacientes continúan usando la app Android existente.

## Abrir en Android Studio

1. Abrir esta carpeta completa, **no solamente `android/`**.
2. Habilitar los plugins **Flutter** y **Dart**. SDK local: `C:\Flutter\flutter`.
3. Ejecutar `flutter pub get` y seleccionar el emulador Android.
4. Ejecutar la configuración `main.dart`.

Desarrollado y comprobado con Flutter **3.47.9**, Dart **3.13.7**, Java del Android
Studio instalado y el emulador `emulator-5554`. La app tiene un identificador propio
(`com.mindcluster.safediary_clinical`) y no reemplaza la app de pacientes.

## Backend

Iniciar `safediary-platform` con Java 21 y PostgreSQL. El backend local debe
responder en `http://localhost:8080`. El emulador usa:

```powershell
flutter run -d emulator-5554 --dart-define=API_BASE_URL=http://10.0.2.2:8080
```

El valor predeterminado ya es `http://10.0.2.2:8080`. Para un dispositivo físico
conectado por USB:

```powershell
adb reverse tcp:8080 tcp:8080
flutter run --dart-define=API_BASE_URL=http://127.0.0.1:8080
```

En producción configurar un backend HTTPS propio:

```powershell
flutter build apk --release --dart-define=API_BASE_URL=https://TU_BACKEND
```

HTTP sin cifrar está habilitado únicamente en los manifiestos de desarrollo y
perfil. Release rechaza una configuración HTTP. Antes de distribuir una versión
release configurar una clave de firma de producción propia.

## Flujo implementado

- Acceso y registro exclusivamente profesionales, token guardado con
  `flutter_secure_storage`, recuperación de sesión y salida por 401.
- **Agenda:** calendario semanal, selector de fecha, citas por día, próxima
  atención y edición de disponibilidad semanal con confirmación de reemplazo.
- **Pacientes:** solicitudes, contactos activos y archivados, búsqueda por ID,
  aceptación/rechazo y chat de coordinación con borrador, teclado y consulta
  periódica mientras la pantalla está visible.
- **Propuestas:** horarios libres del servidor, validación de conflicto y envío
  al paciente, con hora y minutos elegibles dentro de la disponibilidad. Al
  aceptar, el servidor bloquea todos los rangos solapados. En el entorno local
  `dev` la cita se confirma sin cobro; fuera de pruebas conserva el flujo de pago.
- **Atención:** detalle de cita, acceso a la videollamada dentro de su ventana,
  cierre operativo y lectura de resumen solo con consentimiento vigente.
- **Pagos:** estado y onboarding Stripe Connect, tarifa pública real y edición
  de ficha. No se inventan balances, movimientos ni retiros no disponibles.
- **Perfil:** crear/editar ficha, tarifa, especialidades, verificación mediante
  referencia privada, publicación y ocultación.

Los nombres privados de pacientes no están disponibles en el contrato del
directorio: se muestran como `Paciente #id`. La app no descarga diarios ajenos.
No se persisten mensajes ni resúmenes en disco y no se envían tokens a las URLs
externas de Stripe ni de videollamada.

Ver [contrato y límites actuales](docs/API_CONTRACT.md).

## Probar con las cuentas locales

Si ya se ejecutó `safediary-platform/scripts/Seed-LocalClinicians.ps1`, se puede
usar **ana.torres.demo@example.test** con la clave **SafeDiaryDemo2026!**.
Son credenciales públicas de desarrollo para perfiles ficticios; no usarlas en
producción. Los contactos y citas enviados desde la app de pacientes aparecerán
aquí sin duplicar la base de datos.

## Validación

```powershell
flutter analyze
flutter test
flutter build apk --debug --target-platform android-x64
```

Prueba de navegación contra el backend local, con una cuenta de prueba:

```powershell
flutter drive -d emulator-5554 --driver=test_driver/integration_test.dart --target=integration_test/clinical_app_test.dart --dart-define=TEST_EMAIL=ana.torres.demo@example.test --dart-define=TEST_PASSWORD=SafeDiaryDemo2026!
```

Esta prueba consulta la cuenta, agenda, pacientes, conversación, pagos y perfil;
no envía mensajes, propone horarios ni realiza cobros. Sus capturas quedan en
`../artifacts/flutter-clinical/`. No introducir credenciales reales en comandos
compartidos o en el repositorio.

## Organización

```text
lib/
  app/           composición de dependencias, sesión y navegación principal
  agenda/        citas, disponibilidad, propuestas y atención
  patients/      solicitudes de contacto y chat de coordinación
  payments/      cuenta de cobros y onboarding Stripe Connect
  shared/        identidad, perfil, HTTP, almacenamiento seguro y UI común
```

Cada bounded context contiene `domain/models`, `domain/repositories`,
`infrastructure/repositories` y `presentation/views` + `presentation/viewmodels`,
siguiendo la organización del proyecto Android. Cada módulo conserva su estado,
carga, errores y contrato de repositorio. `app` coordina la sesión y conecta los
tres módulos; no almacena sus listas ni su estado de cobros.

Ver [límites y comunicación entre módulos](docs/BOUNDED_CONTEXTS.md).

El diseño sigue `SafeDiary_Doc/docs/30-chap-3.md` y los mockups profesionales
M27–M31. Incluye el logo original y Roboto Flex; su licencia se conserva en
`assets/fonts/OFL.txt`.

Referencias técnicas: [Flutter Networking](https://docs.flutter.dev/data-and-backend/networking),
[Flutter Secure Storage](https://pub.dev/packages/flutter_secure_storage),
[URL Launcher](https://pub.dev/packages/url_launcher).

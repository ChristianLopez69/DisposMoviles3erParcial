<<<<<<< HEAD
# Campus Pulse — Fases 1 y 2

Base modular de una aplicación Flutter para reportar problemas del campus con
fotografías, autenticación local y servicios preparados para el backend
intermediario de análisis.

## Estructura de `lib/`

```text
lib/
├── controllers/                  # Reservado para controladores transversales
├── core/
│   ├── constants/                # Configuración, roles, estados, tablas y rutas
│   ├── theme/                    # Paleta, tipografía y ThemeData retrofuturistas
│   └── utils/                    # Hash de contraseña y utilidades compartidas
├── data/
│   ├── database/                 # SQLite, esquema, migraciones y seed de ADMIN
│   └── local_storage/            # Fotografías en almacenamiento privado
├── features/
│   ├── auth/                     # Registro, login, controlador y binding
│   └── reports/                  # Módulo de reportes (futuro)
├── models/                       # UserModel y ProblemReportModel
├── routes/                       # Rutas GetX, guards y binding global
├── services/                     # Sesión, fotos y backend intermediario
└── shared/                       # Componentes reutilizables (futuros)
```

## Inicialización local

`AppDatabase.initialize` crea el esquema SQLite y acepta
`BootstrapAdminCredentials` opcionales. Para crear el primer ADMIN, el punto de
composición de la aplicación debe inyectar credenciales locales; no hay una
contraseña predeterminada en el código. Si ya existe un ADMIN, el seed no
sobrescribe su cuenta. `createUser` solo admite el rol `STUDENT`.

Las imágenes se copian con `ImageLocalStorage.savePickedImage` y el modelo
guarda la ruta devuelta. Antes de borrar un reporte se debe coordinar también la
eliminación de su imagen con `deleteImage`; la utilidad rechaza rutas fuera de
la carpeta privada.

## Verificación de la base de Fase 1

- Ejecutar `flutter analyze` y `flutter test`.
- Probar en dispositivos Android/iOS la apertura de SQLite, claves foráneas,
  seed idempotente y selección/copia/eliminación de fotos.
- Confirmar la política de credenciales para provisionar el ADMIN y el flujo de
  cambio o recuperación de contraseña.
- Definir contratos funcionales para categorías, urgencias, estados y tipos de
  reportante antes de implementar formularios y servicios.
- Revisar permisos de cámara/galería, almacenamiento disponible y tratamiento
  de errores en los flujos de UI.

## Fase 2 — autenticación y servicios locales

### Módulos añadidos

```text
lib/
├── data/repositories/            # Consultas SQLite y permisos de datos
├── features/auth/
│   ├── bindings/                 # Inyección del controlador de autenticación
│   ├── controllers/              # Estado reactivo, login, registro y logout
│   └── pages/                    # Login, registro y marco visual compartido
├── routes/                       # Rutas GetX, guards, binding y destinos provisionales
└── services/                     # Sesión, fotos y cliente HTTP intermediario
```

`main()` inicializa `sqflite_common_ffi` en Windows, Linux y macOS antes de
abrir SQLite. En Android/iOS se conserva el factory nativo de `sqflite`.

### Provisionar el ADMIN local de prueba

El registro público crea solo `STUDENT`. Para sembrar un ADMIN en una instalación
nueva de desarrollo, pasa ambas variables en una ejecución local controlada:

```powershell
flutter run --dart-define=BOOTSTRAP_ADMIN_EMAIL=<identificador-local> --dart-define=BOOTSTRAP_ADMIN_PASSWORD=<clave-local-de-prueba>
```

Los valores de `--dart-define` quedan incorporados al binario, así que este
mecanismo es solo para desarrollo/pruebas: no uses credenciales reales ni
distribuyas ese build. Si ya hay un ADMIN, el seed no cambia sus credenciales.
Sin las dos variables, la app informa que no se sembró una cuenta ADMIN y el
registro de STUDENT permanece disponible.

### Contrato del backend de análisis

`GeminiBackendService` envía multipart `POST <baseUrl>/reports/analyze` al
endpoint intermediario configurado con `GEMINI_BACKEND_BASE_URL`. El formulario
contiene `image` y, opcionalmente, `location` y `context`. El backend debe
responder JSON con strings no vacíos `title`, `category`, `urgency` y
`technicalDescription` (también se acepta el objeto dentro de `data`). Flutter
no incluye una clave Gemini ni llama directamente al proveedor.

### Flujo manual antes de Fase 3

1. En instalación limpia con credenciales de prueba inyectadas, confirmar que
   se crea un ADMIN y reiniciar para verificar que el seed no sobrescribe la
   cuenta.
2. Desde login, abrir registro e intentar enviar campos vacíos: deben aparecer
   errores de requerido; un identificador de texto libre debe aceptarse sin
   validar formato o dominio de correo.
3. Registrar un STUDENT, comprobar la redirección al destino provisional y
   cerrar sesión.
4. Iniciar sesión con ese STUDENT; comprobar contraseña incorrecta y correcta,
   y confirmar que el registro no permite solicitar rol ADMIN.
5. Iniciar sesión con el ADMIN provisionado y comprobar la ruta administrativa.
6. Navegar directamente a una ruta protegida sin sesión y con un rol no
   autorizado: debe redirigir a login o al destino permitido.
7. Probar cámara/galería y cancelación en dispositivo. El análisis IA requiere
   un backend intermediario disponible; verificar por separado timeout, HTTP no
   exitoso y respuesta JSON mal formada.

## Fase 3 — dashboard y ciclo de vida de reportes

### Módulos finales

```text
lib/
├── features/home/
│   ├── bindings/home_binding.dart
│   ├── controllers/home_controller.dart
│   └── pages/home_page.dart
├── features/report_create/
│   ├── bindings/create_report_binding.dart
│   ├── controllers/create_report_controller.dart
│   └── pages/create_report_page.dart
├── features/report_detail/
│   ├── bindings/report_detail_binding.dart
│   ├── controllers/report_detail_controller.dart
│   └── pages/report_detail_page.dart
└── shared/widgets/report_card.dart
```

Los controladores publican valores Rx que las páginas consumen mediante `Obx`.
El dashboard usa `ReportRepository` para cargar todos los registros solo con
`ADMIN` y filtra por cuenta para `STUDENT`. Al volver de crear o abrir un detalle,
recarga la lista para reflejar cualquier alta o cambio de estado.

La selección de cámara/galería se copia al almacenamiento privado de inmediato.
Al guardar, el registro SQLite conserva la ruta de esa copia; al descartar un
borrador se elimina esa foto; al eliminar un reporte se intenta borrar la foto
antes de borrar la fila. Si la escritura SQLite falla después de borrar la foto,
la interfaz informa del estado parcial en vez de ocultarlo.

El análisis es opcional: solo se ejecuta mediante `GeminiBackendService` hacia
`GEMINI_BACKEND_BASE_URL`. Sin backend configurado o disponible, se puede seguir
completando y guardando el formulario manualmente.

### Guía de pruebas funcionales end-to-end

1. **STUDENT:** en una instalación limpia, registrar una cuenta con un
   identificador de texto libre; iniciar sesión y confirmar el dashboard con
   conteos activos/resueltos y sin reportes de otras cuentas.
2. **Crear reporte manual:** abrir `NUEVO REPORTE`, seleccionar/capturar foto,
   completar ubicación, título, categoría, urgencia y descripción, guardar y
   comprobar la tarjeta en el feed. Abrir el detalle, volver y verificar que se
   conserva el reporte.
3. **Cancelar borrador:** elegir foto y cancelar con el botón o navegación atrás;
   confirmar el descarte. Verificar que la copia privada ya no existe.
4. **Análisis IA:** configurar un backend intermediario y revisar que la
   solicitud multipart incluye la foto, ubicación y contexto; confirmar que los
   campos sugeridos siguen editables. Probar backend sin conexión, timeout,
   HTTP no exitoso y JSON inválido, y comprobar que el formulario manual sigue
   funcionando.
5. **ADMIN:** provisionar el ADMIN de prueba en una instalación nueva, iniciar
   sesión y comprobar el feed global, contadores y filtros por estado/urgencia.
6. **Gestión:** abrir un reporte de STUDENT, cambiar su estado entre
   `PENDIENTE`, `EN_REVISION` y `RESUELTO`; volver al dashboard y confirmar
   contadores y badge actualizados.
7. **Borrado físico:** desde ADMIN o desde la cuenta propietaria, confirmar
   eliminación del reporte. Verificar que desaparece de SQLite/listados y que
   también deja de existir el archivo privado de imagen.
8. **Control de acceso:** intentar abrir directamente un detalle de otro
   estudiante; la consulta debe rechazarse. Confirmar que solo ADMIN puede
   cambiar estados y que el logout vuelve a login.
=======
# DisposMoviles3erParcial
chavales este es el proyecto de dispos moviles xd
>>>>>>> 8fbc2760672b56c796c1678655ca9875aff2265c

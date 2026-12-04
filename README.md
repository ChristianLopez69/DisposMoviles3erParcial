# Campus Pulse — Dispositivos Móviles (3er parcial)

App Flutter para que la comunidad de la UCB reporte problemas del campus
(infraestructura, eléctrico, plomería, limpieza, etc.) con una fotografía.
Gemini analiza la foto y propone título, categoría, urgencia y descripción
técnica; el reporte se guarda localmente en SQLite y un ADMIN gestiona su
estado.

La app necesita internet para el análisis con IA: es una plataforma de apoyo
a la universidad, igual que sus sistemas actuales.

## Configuración (cada integrante, una sola vez)

1. Instala dependencias:

   ```powershell
   flutter pub get
   ```

2. Copia `env.example.json` como `env.json` en la raíz del proyecto y
   completa tus valores:

   ```json
   {
     "GEMINI_API_KEY": "tu-clave-de-google-ai-studio",
     "BOOTSTRAP_ADMIN_EMAIL": "admin@ucb.edu.bo",
     "BOOTSTRAP_ADMIN_PASSWORD": "una-clave-de-prueba"
   }
   ```

   La clave se obtiene gratis en <https://aistudio.google.com/apikey>.
   `env.json` está en `.gitignore`: **nunca lo subas a GitHub**.

3. Ejecuta:
   - **VS Code:** `F5` (usa la configuración *Campus Pulse* de
     `.vscode/launch.json`, que ya pasa `env.json`).
   - **Terminal:**

     ```powershell
     flutter run --dart-define-from-file=env.json
     ```

El ADMIN se crea solo en la primera ejecución (si ya existe uno, no se
modifica). Si cambias sus credenciales después, desinstala la app o borra
`campus_pulse.db` para que se vuelva a crear.

## Estructura de `lib/`

```text
lib/
├── core/
│   ├── constants/       # Configuración, roles, estados, urgencias, categorías, tablas
│   ├── theme/           # Colores, tipografía y ThemeData
│   └── utils/           # Hash de contraseñas (SHA-256 + sal)
├── data/
│   ├── database/        # SQLite: esquema, seed del ADMIN, factory para escritorio
│   ├── local_storage/   # Copia privada de las fotos
│   └── repositories/    # Consultas SQLite con control de permisos por rol
├── features/
│   ├── auth/            # Login y registro
│   ├── home/            # Dashboard (STUDENT: sus reportes / ADMIN: todos)
│   ├── report_create/   # Foto → análisis Gemini → guardar
│   └── report_detail/   # Detalle, cambio de estado (ADMIN) y borrado
├── models/              # UserModel y ProblemReportModel
├── routes/              # Rutas GetX, RoleGuard y binding global
├── services/            # Sesión, fotos y cliente de Gemini
└── shared/widgets/      # Componentes reutilizables
```

## Cómo funciona

- **Roles:** el registro público crea solo cuentas `STUDENT`. El `ADMIN` sale
  de `env.json`. `RoleGuard` protege las rutas y los repositorios vuelven a
  validar permisos (un STUDENT no puede leer ni borrar reportes ajenos).
- **Análisis IA:** `GeminiBackendService` consulta los modelos disponibles para
  la clave, envía la foto a la API de Gemini y exige un JSON con `title`,
  `category`, `urgency` y `technicalDescription`. Si la foto no muestra un
  problema del campus, Gemini la rechaza y se muestra el motivo.
- **Verificación del diagnóstico:** Gemini devuelve el diagnóstico más probable
  y hasta 2 alternativas. El usuario elige la que corresponde a su problema; si
  ninguna sirve, toca *"Ninguna es correcta"*, escribe una aclaración corta y la
  foto se vuelve a analizar con esa pista. En `ai_analysis` queda registrado si
  el usuario eligió una alternativa o corrigió a la IA, para que el ADMIN lo vea.
- **Categorías:** hay una sola lista oficial, `ReportCategories` en
  `core/constants/report_constants.dart`.
- **Fotos:** se copian al almacenamiento privado al elegirlas; si se descarta
  el borrador se eliminan. Al borrar un reporte se elimina primero el registro
  y después la foto.
- **Escritorio:** en Windows/Linux/macOS `main()` activa `sqflite_common_ffi`.

## Pruebas

```powershell
flutter analyze
flutter test
```

Flujo manual recomendado:

1. Registrar un STUDENT, crear un reporte con foto y análisis IA, y verlo en el
   dashboard.
2. En una foto con varios objetos, elegir una alternativa distinta a la "más
   probable" y luego probar *"Ninguna es correcta"* con una aclaración.
3. Probar una foto que no sea un problema (selfie, comida): debe rechazarse.
4. Descartar un borrador con foto y confirmar que se elimina.
5. Entrar como ADMIN: ver todos los reportes, cambiar estados
   (`PENDIENTE` → `EN_REVISION` → `RESUELTO`) y eliminar uno.
6. Abrir el detalle de un reporte ajeno como STUDENT: debe rechazarse.

## Trabajo en grupo (GitHub)

- Trabaja en una rama propia (`git checkout -b feature/lo-que-haces`) y abre
  un Pull Request hacia `main`.
- Antes de subir: `flutter analyze` y `flutter test` sin errores.
- Si un merge deja marcas `<<<<<<<`, `=======` o `>>>>>>>`, resuélvelas antes
  de hacer commit.

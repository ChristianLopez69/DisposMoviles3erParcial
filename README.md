# Campus Pulse — Fase 1

Base local de una aplicación Flutter para reportar problemas del campus con
fotografías. Esta fase deja listos los modelos y la infraestructura; no agrega
pantallas, autenticación interactiva ni llamadas remotas o a Gemini.

## Estructura de `lib/`

```text
lib/
├── controllers/                  # Controladores GetX (fases posteriores)
├── core/
│   ├── constants/                # Configuración, roles, estados, tablas y rutas
│   ├── theme/                    # Paleta, tipografía y ThemeData retrofuturistas
│   └── utils/                    # Hash de contraseña y utilidades compartidas
├── data/
│   ├── database/                 # SQLite, esquema, migraciones y seed de ADMIN
│   └── local_storage/            # Fotografías en almacenamiento privado
├── features/
│   ├── auth/                     # Módulo de autenticación (futuro)
│   └── reports/                  # Módulo de reportes (futuro)
├── models/                       # UserModel y ProblemReportModel
├── routes/                       # Configuración de rutas GetX (futura)
├── services/                     # Servicios de dominio (futuros)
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

## Verificación antes de Fase 2

- Ejecutar `flutter analyze` y `flutter test`.
- Probar en dispositivos Android/iOS la apertura de SQLite, claves foráneas,
  seed idempotente y selección/copia/eliminación de fotos.
- Confirmar la política de credenciales para provisionar el ADMIN y el flujo de
  cambio o recuperación de contraseña.
- Definir contratos funcionales para categorías, urgencias, estados y tipos de
  reportante antes de implementar formularios y servicios.
- Revisar permisos de cámara/galería, almacenamiento disponible y tratamiento
  de errores en los flujos de UI.

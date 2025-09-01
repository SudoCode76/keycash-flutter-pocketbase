# KeyCash — Control de Presupuesto Personal (Flutter + PocketBase)

KeyCash es una app móvil para gestionar finanzas personales con:
- Registro rápido de ingresos y gastos (con categorías propias).
- Resumen diario y reportes mensuales por categorías.
- Chat asesor financiero (Gemini) que usa tu contexto real (mes actual/anterior).
- Autenticación con sesión persistente (PocketBase).

Este README te guía para levantar PocketBase, configurar la app Flutter y entender la arquitectura del proyecto.

---

## Tabla de contenidos
- [Tecnologías](#tecnologías)
- [Arquitectura del Proyecto](#arquitectura-del-proyecto)
- [Colecciones y Modelo de Datos (PocketBase)](#colecciones-y-modelo-de-datos-pocketbase)
- [Reglas de Seguridad (PocketBase)](#reglas-de-seguridad-pocketbase)
- [Configuración y Ejecución](#configuración-y-ejecución)
    - [1) Backend: PocketBase](#1-backend-pocketbase)
    - [2) App: Flutter](#2-app-flutter)
- [Variables/Constantes Importantes](#variablesconstantes-importantes)
- [Chat Asesor (Gemini)](#chat-asesor-gemini)
- [Notas y Consejos](#notas-y-consejos)
- [Solución de Problemas](#solución-de-problemas)
- [Licencia](#licencia)

---

## Tecnologías
- Flutter (Material 3, Provider)
- PocketBase (auth, colecciones, reglas)
- Google Generative AI (Gemini) para el chat asesor
- SharedPreferences (persistencia de sesión y tema)

---

## Arquitectura del Proyecto

Estructura lógica (archivos clave):

- core/
    - constants/
        - `app_constants.dart` (dimensiones/tiempos y `pocketbaseUrl`)
        - `ai_constants.dart` (modelo Gemini y systemPrompt)
    - theme/
        - `app_theme.dart`, `app_colors.dart`, `app_text_styles.dart`
- data/
    - services/
        - `pocketbase_service.dart` (AuthStore persistente, CRUD PB)
- presentation/
    - pages/
        - auth: `splash_page.dart`, `login_page.dart`
        - home: `home_page.dart`
        - transactions: `add_transaction_page.dart`
        - reports: `reports_page.dart`, `monthly_report_detail_page.dart`
        - categories: `categories_page.dart`
        - profile: `profile_page.dart`
        - chat: `chat_page.dart`
    - providers:
        - `auth_provider.dart`, `transaction_provider.dart`, `reports_provider.dart`, `theme_provider.dart`, `chat_provider.dart`
    - widgets:
        - `main_navigation.dart`, `message_bubble.dart`, `glass_card.dart`, etc.
- features/chat/
    - services: `gemini_service.dart`
    - helpers: `finance_context_builder.dart`
    - models: `chat_message.dart`
- `main.dart`, `routes/app_router.dart`

Flujo:
- Splash intenta autologin (refresh token PB) → Login o Home.
- Home muestra resumen de hoy; se cargan transacciones del día y categorías del usuario.
- AddTransaction guarda transacciones con fecha en UTC (inicio del día).
- Reports calcula resumen mensual (mes actual/anterior) y detalle por categorías.
- Chat genera contexto financiero del usuario y conversa con Gemini.

---

## Colecciones y Modelo de Datos (PocketBase)

Colecciones utilizadas:
- users (nativa de PB)
    - Campos adicionales usados por la app:
        - `name` (string)
        - `moneda` (string, por defecto "BOB")
- categorias
    - `nombre` (text)
    - `tipo` (select: "ingreso" | "gasto")
    - `color` (text, hex p.ej. "#FF5722")
    - `icono` (text, nombre de icono)
    - `activo` (bool, default true)
    - `user_id` (relation → users)
- transacciones
    - `monto` (number)
    - `descripcion` (text)
    - `fecha` (date/datetime, guardado en UTC)
    - `tipo` (select: "ingreso" | "gasto")
    - `categoria_id` (relation → categorias)
    - `usuario_id` (relation → users)

Relaciones:
- categorias.user_id → users.id
- transacciones.usuario_id → users.id
- transacciones.categoria_id → categorias.id

Indices recomendados (opcional, rendimiento):
- categorias: index compuesto (user_id, activo, tipo)
- transacciones: index compuesto (usuario_id, fecha), y simple en tipo

---

## Reglas de Seguridad (PocketBase)

Asegura que cada usuario sólo vea/gestione sus datos.

Ejemplo de reglas (PB UI → Collections → Rules):

categorias:
- List: `@request.auth.id != "" && user_id = @request.auth.id && activo = true`
- View: `user_id = @request.auth.id`
- Create: `user_id = @request.auth.id`
- Update: `user_id = @request.auth.id`
- Delete: `user_id = @request.auth.id`

transacciones:
- List: `@request.auth.id != "" && usuario_id = @request.auth.id`
- View: `usuario_id = @request.auth.id`
- Create: `usuario_id = @request.auth.id`
- Update: `usuario_id = @request.auth.id`
- Delete: `usuario_id = @request.auth.id`

Notas:
- En el cliente, al crear categorías/transacciones, se envían `user_id`/`usuario_id` con el ID del authStore.
- Ajusta CORS en PocketBase si sirves la app en dispositivo/emulador (ver docs PB).

---

## Configuración y Ejecución

### 1) Backend: PocketBase

1. Descarga PocketBase (https://pocketbase.io)
2. Inicia el server:
   ```bash
   ./pocketbase serve --http=0.0.0.0:8090
   ```
3. Abre el Admin UI: http://localhost:8090/_/
4. Crea las colecciones:
    - users (usar la nativa de PB; añade campo `moneda` string opcional)
    - categorias (campos según modelo)
    - transacciones (campos según modelo)
5. Define las Reglas de Seguridad (ver sección anterior).
6. Opcional: crea un usuario de prueba desde la app o desde PB UI.

Producción:
- Configura dominio/SSL, ajusta CORS, backups y variables de entorno del host.

### 2) App: Flutter

Requisitos:
- Flutter 3.x (Material 3)
- Dart SDK compatible

Instalación:
```bash
flutter pub get
```

Configurar constantes:
- `core/constants/app_constants.dart` → `pocketbaseUrl`:
  ```dart
  static const String pocketbaseUrl = 'http://TU_HOST_O_IP:8090';
  ```

Variables sensibles:
- Recomendado usar `--dart-define` para la API key de Gemini:
    - Define en tiempo de build/ejecución:
      ```bash
      flutter run \
        --dart-define=GEMINI_API_KEY=tu_api_key \
        --dart-define=POCKETBASE_URL=http://TU_HOST_O_IP:8090
      ```
    - Ajusta el código para leer estas defines, o reemplaza temporalmente en `AiConstants` (solo para pruebas locales). No publiques claves reales en el repo.

Ejecución:
```bash
flutter run
```

Rutas:
- `/` → Splash
- `/login` → Login/Registro
- `/home` → Navegación principal (tabs)
- `/chat` → Abre la pestaña de Chat directamente

---

## Variables/Constantes Importantes

- `core/constants/app_constants.dart`
    - `pocketbaseUrl`: URL base de PocketBase (se usa en PocketBaseService)
- `features/chat/constants/ai_constants.dart`
    - `model`: modelo Gemini (p.ej. `gemini-2.0-flash`)
    - `apiKey`: NO recomendamos hardcodear. Usa `--dart-define`.
    - `systemPrompt`: instrucciones del asesor financiero
- Duplicadas/No usadas:
    - `core/constants/api_constants.dart` tiene nombres de colecciones en inglés; la app usa `categorias` y `transacciones` en español. Unifica para evitar confusión.

---

## Chat Asesor (Gemini)

- `FinanceContextBuilder.buildMonthlyContext()` arma un contexto compacto con:
    - Mes actual y anterior (ingresos, gastos, balance).
    - Top categorías del mes.
    - Top gastos del mes.
- `GeminiService`:
    - Inicializa `GenerativeModel` con `systemInstruction`.
    - `generateReplyStream` hace streaming de tokens al UI.
- `ChatProvider` concatena historial y actualiza el mensaje del asistente en vivo.

Recomendaciones:
- Mueve la API key a `--dart-define` o un secure keystore.
- Ajusta el system prompt y límites si deseas respuestas más cortas/largas.

---

## Notas y Consejos

- Zona Horaria y “hoy”:
    - Las transacciones se guardan con fecha en UTC al inicio del día seleccionado.
    - Para obtener “hoy”, se implementaron dos métodos: filtro local por fecha (YYYY-MM-DD) y rango con UTC. En ambientes con husos horarios variables, el rango UTC suele ser más robusto.
- Moneda:
    - El usuario tiene `moneda` en `users`. Homologa los formatos en UI (algunos lugares usan “Bs.” y otros “$”). Puedes centralizar formateo según `moneda`.
- Navegación a Chat:
    - En `main_navigation.dart` la lista de páginas coloca Chat en índice 4, pero `chatTabIndex` está en 5. Si usas la ruta `/chat`, ajusta `chatTabIndex = 4` o reordena las páginas para que coincidan.
- Seguridad:
    - No subas claves ni URLs sensibles al repo público.
    - Revisa CORS de PocketBase para permitir el origen de tu app durante el desarrollo.

---

## Solución de Problemas

- “Usuario no autenticado”
    - Asegúrate de haber iniciado sesión y que `PocketBaseService.initialize()` se ejecute antes de `runApp` (está en `main.dart`).
    - Revisa que la URL de PB sea accesible desde el dispositivo/emulador (mismo segmento de red o usa IP pública).
- No aparecen categorías al registrar
    - En registro se crean categorías por defecto. Revisa logs y reglas de `categorias`. Verifica que `user_id` se está seteando.
- Reporte mensual vacío
    - Verifica que `fecha` de transacciones sea del mes/año esperado. Chequea logs de `getResumenMensualCorregido`.
- Errores de CORS
    - Configura CORS en PocketBase si accedes desde dispositivos diferentes al servidor.

---

## Licencia

Este proyecto se distribuye con fines educativos y puede contener claves o URLs de ejemplo. Antes de publicar en producción:
- Quita claves sensibles.
- Configura reglas de seguridad.
- Revisa la licencia que desees aplicar (MIT, Apache-2.0, etc.).

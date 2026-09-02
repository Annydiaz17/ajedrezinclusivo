# Documentación — S'kaqe (Ajedrez Inclusivo)

Instalación y ejecución local: [`SETUP.md`](SETUP.md).

**Paquete de entrega académica** (SRS, UML, ER, UI/UX, pruebas, manuales): [`entrega/00-indice.md`](entrega/00-indice.md).

Documentación del prototipo académico:

**Diseño de un sistema accesible de ajedrez basado en Inteligencia Artificial para personas con discapacidad visual.**

## Arquitectura actual

- **Cliente:** aplicación móvil Flutter (Android / iOS)
- **API:** Node.js + Express + TypeScript
- **Reglas:** `chess_controller` en el dispositivo
- **Oponente:** Stockfish en el dispositivo
- **Entrenador:** Gemini (`@google/genai`) a través de Express
- **Datos:** Supabase PostgreSQL + Prisma 6.16.3 (`User`, `AccessibilitySettings`, `Game`, `Move`, `Lesson`, `LessonStep`, `UserLessonProgress`, `ExerciseAttempt`)
- **Auth:** JWT propio en Express (no Supabase Auth); modo invitado en Flutter sin cuenta

Gemini no sustituye a Stockfish ni decide la legalidad de las jugadas.

## Configurar Gemini

1. Copia `backend/.env.example` a `backend/.env`.
2. Define `GEMINI_API_KEY` (solo en ese archivo local).
3. Opcional: `GEMINI_MODEL=gemini-3.6-flash` y `GEMINI_TIMEOUT_MS=45000`.
4. Arranca el backend: `cd backend && npm install && npm run dev`.

La clave no debe ir en Flutter, en Git ni en logs.

## PostgreSQL (Supabase), Prisma y autenticación

Ver `backend/README.md`. Resumen:

1. Copia `DATABASE_URL` (Transaction pooler) y `DIRECT_URL` (Session pooler) desde **Connect** (snippet Prisma).
2. Define `JWT_SECRET` y `JWT_EXPIRES_IN` en `backend/.env`.
3. `npx prisma generate` y `npx prisma migrate deploy`.
4. `POST /api/auth/register` y `POST /api/auth/login` devuelven un JWT propio.
5. `GET /api/auth/me` y los ajustes de accesibilidad exigen `Authorization: Bearer`.
6. `POST /api/ai/chess/coach` sigue siendo público para el modo invitado.

Flutter no habla con Supabase. No uses `service_role` en la app.

Flutter guarda el token en almacenamiento seguro (`flutter_secure_storage`), no en SharedPreferences. Sin sesión válida muestra **Iniciar sesión** / **Crear cuenta** / **Continuar como invitado**.

Las partidas de usuarios autenticados se crean y sincronizan con `POST/GET /api/games`. Un fallo de red no deshace la jugada local; se muestra el estado de sincronización y se puede reintentar. El invitado juega solo en el dispositivo. Al logout se limpia el estado privado en Flutter. **FASE 12:** `GET /api/games/statistics` resume partidas terminadas del JWT (no acepta `userId` del cliente).

El sistema educativo (`GET /api/learning/lessons`) es público. El progreso remoto (`/api/learning/progress`) exige JWT. En el dispositivo, **FASE 11.5** guarda el avance localmente (invitado o cuenta) y lo recupera al reabrir la lección. **FASE 11.6** sincroniza ese avance para usuarios autenticados cuando hay conexión, sin hacer el backend obligatorio para aprender.

Si falta la clave, el backend sigue en pie. El endpoint del entrenador responde `Gemini no está configurado.`

## Endpoint del entrenador

`POST /api/ai/chess/coach`

Cuerpo mínimo para una pregunta conceptual:

```json
{
  "question": "¿Qué es un peón?"
}
```

Cuerpo con contexto de partida:

```json
{
  "question": "¿Por qué mi jugada fue mala?",
  "fen": "rnbqkbnr/pppppppp/8/8/4P3/8/PPPP1PPP/RNBQKBNR b KQkq - 0 1",
  "userColor": "white",
  "lastMove": { "from": "e2", "to": "e4" },
  "history": ["e4"],
  "gameStatus": "playing",
  "engineFacts": {
    "lastMoveLegal": true
  }
}
```

Respuesta:

```json
{
  "answer": "Tu jugada de e2 a e4 es buena porque ocupa el centro..."
}
```

En la app, la explicación se muestra por escrito. El botón **Escuchar explicación** usa el Text-to-Speech existente. No se narra sola.

## Narración educativa

Las lecciones de **Aprender** se pueden escuchar con el mismo TTS de la partida (`SpeechOutputService` → `DeviceSpeechOutputService` → `flutter_tts`). No hay un segundo motor de voz ni llamadas a Gemini.

- Se activa **solo** con **Escuchar paso** o **Escuchar ejercicio**. Abrir la lección, seleccionar una respuesta, responder, cambiar de paso o completar **no** habla solo.
- **Detener narración** cancela la reproducción en curso. Cambiar de paso también detiene la voz activa.
- Respeta `voiceEnabled`, `voiceSpeed`, `voiceVolume` y `voicePitch`. Si la voz está desactivada, se muestra «La narración por voz está desactivada.»
- Narra título, paso y texto. Si hay tablero, describe piezas relevantes en lenguaje natural; **no** lee el FEN.
- Funciona con el contenido ya cargado (invitado o cuenta), sin red adicional.

## FASE 11.4 — Ejercicios y quizzes

Los pasos de ejercicio o quiz se resuelven en el dispositivo (`LessonExercise` → `ExerciseEvaluator` → `ExerciseResult`). Tipos iniciales: opción múltiple, verdadero/falso e identificación de pieza en una posición.

- El usuario elige una opción, pulsa **Responder**, ve el feedback («Correcto» o «Respuesta incorrecta») con explicación en texto y Semantics, y pulsa **Continuar**. No hay avance automático.
- El tablero reutiliza `LessonPositionParser` y `ChessBoard`. El FEN no se muestra ni se narra.
- **Escuchar ejercicio** usa `LessonNarrator` → `SpeechOutputService`. La UI no importa `flutter_tts`.
- No hay llamadas a Gemini ni al API para evaluar. La sincronización remota de intentos queda para una fase posterior.

## FASE 11.5 — Progreso, completado y recompensa educativa

El progreso de la lección se guarda **en el dispositivo** (`LessonProgress` → `LocalLessonProgressRepository` → `shared_preferences`). Invitado y cuenta usan claves distintas (`guest` / `user:{id}`). No se mezclan.

- Un paso de contenido se marca completado al avanzar con **Siguiente** o **Finalizar**.
- Un ejercicio se marca completado al pulsar **Continuar** después de evaluar y mostrar el feedback. Responder o acertar no basta. Una respuesta incorrecta no bloquea: se puede continuar.
- El porcentaje (`n de m` y `%`) se calcula a partir de los pasos completados. No se almacena por separado.
- Al reabrir la lección se restaura el paso. Abandonar la pantalla no borra el avance.
- Al completar todos los pasos: «¡Lección completada!», «Has terminado esta lección.» y «Buen trabajo.»
- Semantics anuncia el porcentaje y los pasos. El color o la barra no son la única señal.
- No hay XP, monedas, ranking ni endpoints nuevos.

## FASE 11.6 — Sincronización del progreso y continuidad entre dispositivos

El progreso local de 11.5 sigue siendo la fuente inmediata de la UI. La sincronización es adicional y solo aplica a usuarios autenticados.

```text
LessonScreen → LearningController → LessonProgressRepository → LessonProgressStore
                     ↓
           LearningProgressSyncService → LearningService (HTTP existente) → Express
```

La UI no llama a Dio, `http` ni endpoints. Reutiliza `UserLessonProgress` y las rutas ya existentes:

- `GET /api/learning/progress`
- `GET /api/learning/lessons/:id/progress`
- `POST /api/learning/lessons/:id/start`
- `PUT /api/learning/lessons/:id/progress`
- `POST /api/learning/lessons/:id/complete`

El backend toma el `userId` del JWT. Un cliente no puede escribir el progreso de otra cuenta.

### Offline-first

Sin internet se pueden abrir lecciones, avanzar, resolver ejercicios, completar y guardar en el dispositivo. Si la sincronización falla, el progreso local se conserva, se marca como pendiente (`pending` / `error`) y se reintenta al abrir **Aprender**, abrir una lección, guardar un paso o iniciar sesión. El login no espera a la red: si no hay conexión, se usa el progreso local.

### Conflictos

Last-write-wins por `updatedAt` (UTC). Si las marcas coinciden, se conserva el lado con más pasos completados (si empatan, el local). En cualquier caso se unen los pasos completados de ambos lados para no perder avance ni una lección ya terminada.

### Invitado

El invitado solo guarda en local (`guest`). No se envía al backend. Al iniciar sesión no se borra ni se fusiona automáticamente con la cuenta: no hay decisión de producto para migrarlo. Al cerrar sesión no se mezcla con otro usuario ni se borra el progreso remoto; las claves `user:{id}` permanecen en el dispositivo.

### Errores

Un timeout o un error temporal deja el progreso pendiente. No se elimina el avance local. Puede mostrarse «Sin conexión» o «Pendiente de sincronización» de forma discreta.

## FASE 12 — Estadísticas de partidas

`GET /api/games/statistics` (JWT). El `userId` sale del token. Sin partidas terminadas ni abandonadas, Flutter muestra un estado vacío y un botón para jugar.

- **Total, victorias, derrotas, empates y %:** solo partidas `FINISHED`. Victoria/derrota = `result` (`WHITE_WIN` / `BLACK_WIN` / `DRAW`) comparado con `playerColor`.
- **Abandonadas:** `status = ABANDONED`. No se cuentan como derrota ni en los movimientos.
- **En curso (`ACTIVE`):** no entran en el resumen.
- **Movimientos:** suma, promedio, máxima y mínima de `moveCount` en partidas terminadas.
- **Por color:** las mismas métricas filtradas por `playerColor`.
- Sin conexión, solo falla esta pantalla; partidas y aprendizaje siguen igual. No hay ranking, XP ni caché offline.

## FASE 13 — Pulido UI/UX y accesibilidad

Identidad visual: acento `#2F2C79` en `AppPalette.accent` (botones, selección, progreso). No se recoloró el tablero ni los fondos neutros. La interfaz usa iconos Material en lugar de emojis. La ayuda describe el tablero y la voz actuales.

## Contenido previsto

- Decisiones de arquitectura
- Guías de accesibilidad (TalkBack / VoiceOver)
- Notas de integración (voz, reglas de ajedrez, Stockfish, Gemini)
- Protocolos de prueba con usuarios

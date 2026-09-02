# Plan de pruebas, casos ejecutados y trazabilidad

## 1. Plan de pruebas

| Nivel | Qué cubre | Entorno |
|-------|-----------|---------|
| Unitario / widget | Flutter (`flutter test`) | CI / local |
| API | Express (`npm test`) | Memoria, sin Gemini real ni Supabase |
| Análisis | `dart analyze`, `npm run lint` | Local |
| Integración release | APK + API Render | Dispositivo (manual) |
| Accesibilidad | TalkBack, contraste, texto grande | Dispositivo (manual) |

**Criterio de salida automatizado (2026-09-02):** 323 tests Flutter, 82 tests backend, lint OK, analyze sin errores.

## 2. Casos automatizados ejecutados (resumen)

### Backend (82 PASS)

| Suite | Cobertura |
|-------|-----------|
| auth.test | Registro, login, JWT, settings |
| chessCoach.test | Validación, timeout, sin exponer API key |
| games.test | CRUD partidas, movimientos, 404 ajeno |
| learning.test | Lecciones, progreso, intentos, aislamiento entre usuarios |
| gameStatistics.test | FINISHED vs ABANDONED vs ACTIVE |

### Flutter (323 PASS)

Incluye, entre otros: tablero, auth (timeout de restore), voz, lecciones, ejercicios, sync de progreso, estadísticas, bienvenida, navegación Home.

## 3. Casos manuales (dispositivo)

Estado: **PENDIENTE** salvo health del API en Render (ejecutado).

| ID | Caso | Resultado |
|----|------|-----------|
| TM-01 | Instalar APK release | Pendiente |
| TM-02 | Abrir y ver bienvenida / login | Pendiente |
| TM-03 | Invitado → nueva partida → mover | Pendiente |
| TM-04 | Stockfish responde | Pendiente |
| TM-05 | TTS detener / repetir | Pendiente |
| TM-06 | Lección + ejercicio | Pendiente |
| TM-07 | Registro / login / logout | Pendiente |
| TM-08 | Mis partidas y estadísticas | Pendiente |
| TM-09 | Sin red: tablero local; con red: sync | Pendiente |
| TM-10 | Alto contraste y texto grande / TalkBack | Pendiente |
| TM-11 | `GET https://skaqe-api.onrender.com/api/health` | PASS (2026-09-02) |

## 4. Matriz de trazabilidad

| RF / HU | Prueba automatizada | Prueba manual |
|---------|---------------------|---------------|
| RF-01 HU-01 | `welcome_screen_test.dart` | TM-02 |
| RF-02/03 HU-03 | `auth.test.ts`, `auth_test.dart` | TM-07 |
| RF-04 HU-02 | `auth_test.dart`, `widget_test.dart` | TM-03 |
| RF-05/06/07 HU-04 | `voice_game_screen_test`, chess tests | TM-03, TM-04 |
| RF-08/09 HU-05 | tests de voz / TTS fakes | TM-05 |
| RF-10/11/12/13 HU-06 | `learning.test.ts`, lesson/exercise tests | TM-06, TM-09 |
| RF-14 HU-04 | `games.test.ts`, game persistence tests | TM-08 |
| RF-15 HU-07 | `gameStatistics.test.ts`, statistics tests | TM-08 |
| RF-16 HU-08 | `widget_test` configuración | TM-10 |
| RF-17 HU-09 | `chessCoach.test.ts` | — |
| RF-18 | health en tests + TM-11 | TM-11 |
| RNF-08 | 323 + 82 PASS | — |

## 5. Defectos conocidos (no bloquean el SRS de prototipo)

- Firma de la APK release: clave debug.
- Render Free: cold start.
- `dart analyze`: 3 infos (welcome_store, stockfish vendido).

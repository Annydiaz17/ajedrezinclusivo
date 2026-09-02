# Arquitectura del sistema

## Vista de contexto

```mermaid
flowchart LR
  U[Persona usuaria / TalkBack] --> F[App Flutter S'kaqe]
  F -->|HTTPS JSON JWT| E[Express Render]
  E --> P[Prisma]
  P --> DB[(PostgreSQL Supabase)]
  E -->|GEMINI_API_KEY| G[Google Gemini]
  F --> S[Stockfish nativo]
  F --> T[TTS del dispositivo]
  F --> M[Micrófono STT]
```

Flutter **no** se conecta a Supabase ni a Gemini.

## Vista de contenedores

| Contenedor | Tecnología | Responsabilidad |
|------------|------------|-----------------|
| `mobile/` | Flutter 3.x | UI, reglas, Stockfish, TTS, token seguro, progreso local |
| `backend/` | Node 20, Express, TypeScript | Auth JWT, partidas, aprendizaje, estadísticas, coach |
| Datos | PostgreSQL + Prisma 6.16.3 | Persistencia |
| Hosting API | Render | `https://skaqe-api.onrender.com` |

## Vista de componentes (móvil)

```text
AuthGate → Welcome | Login | Home
Home → Nueva partida → GameScreen (ChessGameController + Stockfish + Narrator)
     → Aprender → LessonScreen (ejercicios locales + sync)
     → Mis partidas / estadísticas (solo JWT)
     → Configuración / Ayuda
```

Capa HTTP única: `ApiClient` + `ApiConfig` (`--dart-define=API_URL`).

## Vista de componentes (API)

Prefijo `/api`:

| Ruta | Auth |
|------|------|
| `GET /health` | No |
| `POST /ai/chess/coach` | No |
| `POST /auth/register`, `POST /auth/login` | No |
| `GET /auth/me` | JWT |
| `GET/PUT /settings/accessibility` | JWT |
| `CRUD partidas / moves / finish / abandon / statistics` | JWT |
| `GET /learning/lessons` | No |
| Progreso y intentos de lección | JWT |

## Decisiones

1. Legalidad en el dispositivo (`chess_controller`), no en Gemini.
2. Stockfish solo sugiere / juega como oponente.
3. Progreso: local first; sync last-write-wins por `updatedAt`.
4. Invitado no se fusiona automáticamente al crear cuenta.
5. Estadísticas: solo `FINISHED` para W/L/D; `ABANDONED` aparte.

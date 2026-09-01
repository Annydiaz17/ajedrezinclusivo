# Backend — Ajedrez Inclusivo

API Express (TypeScript, módulos ESM) en el puerto **3001**.

Flutter habla con esta API por HTTP. El backend es el único que conoce PostgreSQL, `JWT_SECRET` y `GEMINI_API_KEY`.

## Arquitectura de datos

```text
Flutter  →  Express  →  Prisma 6.16.3  →  Supabase PostgreSQL
```

Flutter **no** se conecta a Supabase. No uses la `service_role` key en la app ni en el código.

La autenticación de usuarios sigue siendo JWT propia (`jose` + Argon2id). No se usa Supabase Auth en esta fase.

## Requisitos

- Node.js 20+
- Proyecto de Supabase (PostgreSQL remoto)

Los tests (`npm test`) **no** necesitan Supabase ni Gemini: usan un repositorio en memoria y un Fake de Gemini.

## Supabase PostgreSQL

No instales PostgreSQL local ni Docker para la base.

1. Entra en [https://supabase.com/dashboard](https://supabase.com/dashboard) y abre **tu** proyecto.
2. Arriba del proyecto pulsa **Connect**.
3. Elige el snippet **Prisma**.
4. Copia `DATABASE_URL` (Transaction pooler, puerto 6543, `pgbouncer=true`) y `DIRECT_URL` (Session pooler, puerto 5432).
5. Sustituye `[YOUR-PASSWORD]` por la contraseña de la base (Settings → Database). Si no la recuerdas, restablécela y copia las URI de nuevo.
6. Pégalas en `backend/.env`. Añade `JWT_SECRET` (texto largo aleatorio; no es la anon key).

### Qué cadena usar con Prisma

En **Connect** elige el snippet de **Prisma**. Quedan dos variables:

| Variable | Tipo | Puerto | Uso |
|----------|------|--------|-----|
| `DATABASE_URL` | Transaction pooler + `pgbouncer=true` | 6543 | Prisma Client (Express) |
| `DIRECT_URL` | Session pooler | 5432 | `prisma migrate` |

Sustituye `[YOUR-PASSWORD]` por la contraseña de la base. Copia las URI del panel; no desactives SSL. No hace falta la `service_role` key.

La conexión Direct (`db.<ref>.supabase.co:5432`) suele ser solo IPv6 y en Windows a menudo no alcanza. El Session pooler (IPv4) sí.

## Variables de entorno

Copia `.env.example` a `.env` y rellena valores **locales**. No subas `.env`.

| Variable | Uso |
|----------|-----|
| `PORT` | Puerto HTTP (3001) |
| `CORS_ORIGIN` | Orígenes web. En desarrollo puede ser `*`. En producción usa una lista concreta. Flutter nativo no usa CORS. |
| `GEMINI_API_KEY` | Entrenador. Vacío = el endpoint responde que no está configurado. |
| `GEMINI_MODEL` | Modelo Gemini |
| `DATABASE_URL` | Transaction pooler (6543) para Prisma Client |
| `DIRECT_URL` | Session pooler (5432) para `prisma migrate` |
| `JWT_SECRET` | Secreto HS256 de **nuestra** auth. Largo y aleatorio. |
| `JWT_EXPIRES_IN` | Caducidad del token (`7d` por defecto) |

## Prisma

Modelos actuales (Prisma **6.16.3**):

- `User`
- `AccessibilitySettings`
- `Game`
- `Move`
- `Lesson`
- `LessonStep`
- `UserLessonProgress`
- `ExerciseAttempt`

### Partidas

Una partida pertenece al usuario del JWT. Flutter no se conecta a Supabase. No hay RLS en `Game`/`Move`: el acceso se filtra con `requireAuth` y `userId` del token. Una partida ajena responde **404**.

| Método | Ruta | Auth | Descripción |
|--------|------|------|-------------|
| POST | `/api/games` | JWT | Crea partida ACTIVE |
| GET | `/api/games` | JWT | Lista propias (`page`, `limit` máx. 50) |
| GET | `/api/games/statistics` | JWT | Estadísticas de partidas terminadas del usuario del token |
| GET | `/api/games/:id` | JWT | Detalle + movimientos (para reanudar) |
| POST | `/api/games/:id/moves` | JWT | Guarda movimiento (transacción con FEN y moveCount) |
| POST | `/api/games/:id/finish` | JWT | Finaliza (`result`, `finalFen`) |
| POST | `/api/games/:id/abandon` | JWT | Abandona; conserva movimientos |

No hay `DELETE /api/games/:id` en esta fase.

Estados: `ACTIVE`, `FINISHED`, `ABANDONED`. Colores: `WHITE`, `BLACK` (si la UI elige aleatorio, se guarda el color real). Dificultades: `BEGINNER`, `EASY`, `INTERMEDIATE`, `ADVANCED`. Resultado: `WHITE_WIN`, `BLACK_WIN`, `DRAW` o `null` si sigue activa.

El JSON público de partida **no** incluye `userId`. Una partida ajena responde el mismo 404 que una inexistente.

Flutter sincroniza movimientos en segundo plano. Un `409` por `ply` duplicado se trata como ya guardado. Lista: `GET /api/games?page=1&limit=20` (máximo 50).

`ply` es el orden absoluto (único por partida). `moveNumber` es el número tradicional (ply 1 y 2 → jugada 1).

```bash
cd backend
npm install
npx prisma generate
npx prisma migrate deploy
npx prisma migrate status
```

No uses `migrate reset` ni `DROP DATABASE`. Si la base de Supabase ya tiene tablas ajenas a esta app, detente.

### Row Level Security (RLS)

Prisma se conecta como rol de base de datos (no desde Flutter). No actives políticas RLS arbitrarias sobre `User`, `AccessibilitySettings`, `Game`, `Move`, `Lesson`, `LessonStep`, `UserLessonProgress` o `ExerciseAttempt`: podrían bloquear al servidor. El aislamiento de partidas y de progreso es JWT + `userId`.

### Sistema educativo

El contenido no se hardcodea en widgets Flutter. Flujo:

```text
Supabase  →  Prisma  →  Express /api/learning  →  LearningService  →  Flutter
```

Modelos: `Lesson` (1:N `LessonStep`), `User` (1:N `UserLessonProgress`), `UserLessonProgress` (1:N `ExerciseAttempt`). `slug` es único. Un usuario tiene como máximo un progreso por lección.

Niveles educativos (`LearningLevel`): `BEGINNER`, `ELEMENTARY`, `INTERMEDIATE`, `ADVANCED`. No usar el nivel de Stockfish.

Tipos de paso (`LessonStepType`): `TEXT`, `EXPLANATION`, `POSITION`, `EXERCISE`, `QUIZ`.

Progreso (`LessonProgressStatus`): `NOT_STARTED` (sin fila o respuesta virtual), `IN_PROGRESS`, `COMPLETED`.

| Método | Ruta | Auth | Descripción |
|--------|------|------|-------------|
| GET | `/api/learning/lessons` | No | Catálogo publicado (`level`, `order`) |
| GET | `/api/learning/lessons/:id` | No | Lección + pasos |
| GET | `/api/learning/progress` | JWT | Progreso del usuario del token |
| GET | `/api/learning/lessons/:id/progress` | JWT | Progreso de una lección o `NOT_STARTED` |
| POST | `/api/learning/lessons/:id/start` | JWT | Crea o recupera progreso (idempotente) |
| PUT | `/api/learning/lessons/:id/progress` | JWT | `currentStep`, `completedSteps` (≥ 0) |
| POST | `/api/learning/lessons/:id/complete` | JWT | Marca `COMPLETED` |
| POST | `/api/learning/lessons/:lessonId/steps/:stepId/attempt` | JWT | Registra intento; sube aciertos/errores |

El JSON de progreso **no** incluye `userId`. `userId` del cuerpo se ignora: siempre sale del JWT. El invitado puede listar lecciones; no puede guardar progreso.

Seed breve: `introduccion-al-ajedrez`, `las-piezas`, `movimiento-del-caballo`.

```bash
npx prisma db seed
```

## Autenticación

Contraseñas: **Argon2id**. Nunca se guarda el texto plano.

JWT (jose, HS256) con `sub`, `userId`, `iat` y `exp`. Cabecera:

```text
Authorization: Bearer TOKEN
```

| Método | Ruta | Auth | Descripción |
|--------|------|------|-------------|
| POST | `/api/auth/register` | no | Crea cuenta y devuelve `accessToken` + `user` |
| POST | `/api/auth/login` | no | Inicia sesión |
| GET | `/api/auth/me` | JWT | Perfil público |
| GET | `/api/settings/accessibility` | JWT | Configuración |
| PUT | `/api/settings/accessibility` | JWT | Actualiza configuración |
| GET | `/api/health` | no | Salud |
| POST | `/api/ai/chess/coach` | no | Entrenador (también en modo invitado) |
| POST | `/api/games` | JWT | Crea partida |
| GET | `/api/games` | JWT | Lista partidas propias |
| GET | `/api/games/statistics` | JWT | Estadísticas del usuario autenticado |
| GET | `/api/games/:id` | JWT | Detalle y movimientos |
| POST | `/api/games/:id/moves` | JWT | Guarda movimiento |
| POST | `/api/games/:id/finish` | JWT | Finaliza |
| POST | `/api/games/:id/abandon` | JWT | Abandona |

Registro: email válido, contraseña mínimo 8 caracteres, nombre 2–80. Email duplicado → 409.

Login incorrecto y usuario inexistente usan el mismo mensaje: `Correo o contraseña incorrectos.`

Seed de desarrollo (opcional, credenciales **DEMO** ficticias):

```bash
npm run prisma:seed
```

- Correo: `demo@ajedrez-inclusivo.local`
- Contraseña: `DemoPass123`

No uses estas credenciales en producción.

## Modo invitado

No hace falta cuenta para jugar. El invitado usa Stockfish, voz, TTS y Gemini en el dispositivo. Su accesibilidad queda **solo en memoria local** hasta que inicie sesión. No se llama a `/api/games`.

Al cerrar sesión, Flutter limpia la lista y la partida activa en memoria. Las filas de Supabase no se borran.

## Scripts

```bash
npm run dev
npm run lint
npm run build
npm test
```

`npm test` no llama a la API real de Gemini ni requiere Supabase.

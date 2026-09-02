# Configuración de desarrollo — S'kaqe

Esta guía es para **ejecutar el proyecto en local**. No describe un backend de producción. Todavía no hay una URL pública del API.

## 1. Requisitos

- Flutter 3.24+ (recomendado 3.44+)
- Dart SDK incluido con Flutter
- Node.js 20+
- Git
- Android Studio (emulador o dispositivo) y/o Xcode
- Un proyecto PostgreSQL (por ejemplo Supabase) **solo si** quieres registro, partidas guardadas, progreso remoto y estadísticas

Los tests del backend **no** necesitan PostgreSQL ni Gemini.

## 2. Clonar e instalar el backend

```bash
git clone https://github.com/Annydiaz17/ajedrezinclusivo.git
cd ajedrezinclusivo
cp backend/.env.example backend/.env
cd backend
npm install
```

## 3. Configurar `backend/.env`

Abre `backend/.env` y rellena **solo en tu máquina**. No lo subas a Git.

Variables que usa el proyecto:

| Variable | Uso |
|----------|-----|
| `PORT` | Puerto HTTP (por defecto `3001`) |
| `CORS_ORIGIN` | Orígenes web. En desarrollo puede ser `*`. Flutter nativo no usa CORS. |
| `NODE_ENV` | `development` en local |
| `GEMINI_API_KEY` | Entrenador. Vacío = el endpoint responde que no está configurado. |
| `GEMINI_MODEL` | Modelo Gemini |
| `GEMINI_TIMEOUT_MS` | Timeout del entrenador |
| `DATABASE_URL` | URI de Prisma Client (pooler) |
| `DIRECT_URL` | URI para `prisma migrate` |
| `JWT_SECRET` | Secreto de la auth propia. Largo y aleatorio. |
| `JWT_EXPIRES_IN` | Caducidad del JWT (`7d` por defecto) |

Si `GEMINI_API_KEY`, `DATABASE_URL` o `JWT_SECRET` están vacíos, el servidor arranca. Se puede jugar como invitado.

Con PostgreSQL configurado:

```bash
cd backend
npx prisma generate
npx prisma migrate deploy
```

Detalle de conexión: `backend/README.md`.

## 4. Instalar Flutter

```bash
cd mobile
flutter pub get
```

## 5. Ejecutar el backend

Desde la raíz:

```bash
npm run dev:backend
```

O:

```bash
cd backend
npm run dev
```

El API de **desarrollo** queda en:

```text
http://localhost:3001
```

Comprueba:

```bash
curl http://localhost:3001/api/health
```

Eso **no** es un host de producción.

## 6. Ejecutar Flutter

```bash
cd mobile
flutter run
```

## 7. `API_URL` con `--dart-define`

La URL del backend **no** se guarda en un `.env` de Flutter. Se pasa al arrancar o al compilar.

Emulador Android (solo desarrollo): `10.0.2.2` es el localhost del PC visto desde el emulador.

```bash
flutter run --dart-define=API_URL=http://10.0.2.2:3001
```

Eso **no** es una URL de producción.

Teléfono físico en la misma Wi‑Fi (solo desarrollo; usa la IP de tu PC):

```bash
flutter run --dart-define=API_URL=http://192.168.x.x:3001
```

Cuando exista un backend público, el mismo mecanismo servirá para release:

```text
flutter build apk --release --dart-define=API_URL=https://URL-REAL
```

No hay `URL-REAL` configurada en este repositorio.

## 9. Render

El build de Render usa `NODE_ENV=production`, así que TypeScript, Prisma CLI y `@types/express` van en `dependencies` (no solo en `devDependencies`).

Build Command:

```text
npm install && npx prisma generate && npx prisma migrate deploy && npm run build
```

Start Command:

```text
npm start
```

Root Directory: `backend`. No definas `PORT`; Render lo asigna.

## 8. Tests

Backend:

```bash
cd backend
npm run lint
npm run build
npm test
```

Flutter:

```bash
cd mobile
dart analyze
flutter test --concurrency=1
```

# Manual de despliegue e instalación

## 1. Requisitos

- Flutter 3.24+ (recomendado 3.44+)
- Node.js 20+
- Git
- Cuenta Render (API) y PostgreSQL (p. ej. Supabase) para datos persistidos
- Android SDK para generar APK

## 2. Código

```bash
git clone https://github.com/Annydiaz17/ajedrezinclusivo.git
cd ajedrezinclusivo
```

No copies `backend/.env` al repositorio. Usa `backend/.env.example`.

## 3. Backend local

```bash
cp backend/.env.example backend/.env
# Edita DATABASE_URL, DIRECT_URL, JWT_SECRET, GEMINI_API_KEY
cd backend
npm install
npx prisma generate
npx prisma migrate deploy
npm run dev
```

Comprueba: `http://localhost:3001/api/health`

Tests:

```bash
npm run lint
npm run build
npm test
```

## 4. Backend en Render

1. Web Service, repo `Annydiaz17/ajedrezinclusivo`.
2. **Root Directory:** `backend`
3. **Build:** `npm install && npx prisma generate && npx prisma migrate deploy && npm run build`
4. **Start:** `npm start`
5. Variables: `NODE_ENV=production`, `DATABASE_URL`, `DIRECT_URL`, `JWT_SECRET`, `GEMINI_API_KEY`, `CORS_ORIGIN`, `JWT_EXPIRES_IN`, `GEMINI_MODEL`, `GEMINI_TIMEOUT_MS`. **No** definas `PORT`.
6. TypeScript y `@types/express` van en `dependencies` para que el build funcione con `NODE_ENV=production`.

URL de producción actual: `https://skaqe-api.onrender.com`

## 5. Cliente Flutter (desarrollo)

```bash
cd mobile
flutter pub get
flutter run --dart-define=API_URL=http://10.0.2.2:3001
```

(`10.0.2.2` = emulador Android. No es producción.)

Teléfono en la misma Wi‑Fi contra un API local:

```bash
flutter run --dart-define=API_URL=http://192.168.x.x:3001
```

Contra Render:

```bash
flutter run --dart-define=API_URL=https://skaqe-api.onrender.com
```

Tests:

```bash
dart analyze
flutter test --concurrency=1
```

## 6. APK de producción

```bash
cd mobile
flutter clean
flutter pub get
flutter build apk --release --dart-define=API_URL=https://skaqe-api.onrender.com
```

Salida: `mobile/build/app/outputs/flutter-apk/app-release.apk`

Esta entrega usa firma **debug** (instalable; no Play Store). Detalle y SHA-256: `RELEASE_NOTES.md` en la raíz del repo.

## 7. Instalar en el dispositivo

Pasar el APK al teléfono e instalar (orígenes desconocidos). Primera apertura: bienvenida, luego login o invitado.

## 8. Verificación rápida

1. `curl https://skaqe-api.onrender.com/api/health`
2. Abrir la app, invitado, una jugada.
3. Opcional: registro y **Mis estadísticas**.

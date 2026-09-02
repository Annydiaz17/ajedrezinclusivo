# Especificación de Requisitos de Software (SRS / ERS)

**Sistema:** S'kaqe — ajedrez inclusivo  
**Versión:** 1.0.0  
**Fecha:** 2026-09-02  
**Alcance:** prototipo académico móvil (Android) con API Express.

## 1. Introducción

### 1.1 Propósito

Definir los requisitos funcionales y no funcionales del sistema S'kaqe, una aplicación de ajedrez accesible para personas con discapacidad visual, con oponente de motor en el dispositivo y persistencia en servidor para usuarios autenticados.

### 1.2 Alcance

Incluye: bienvenida, autenticación JWT, modo invitado, partidas contra Stockfish, aprendizaje con ejercicios, progreso local y remoto, estadísticas, TTS, ajustes de accesibilidad y entrenador Gemini vía backend.

No incluye: ajedrez en línea entre humanos, Supabase Auth, tienda de aplicaciones, ranking competitivo ni chat persistente con el entrenador.

### 1.3 Definiciones

| Término | Significado |
|---------|-------------|
| Invitado | Uso sin cuenta; tablero y TTS locales; sin historial remoto |
| JWT | Token de sesión emitido por Express (`jose`) |
| Stockfish | Motor UCI embebido; no decide legalidad (eso es `chess_controller`) |
| Gemini | Entrenador de texto; no juega la partida |

## 2. Descripción general

Arquitectura cliente–servidor. Flutter no habla con PostgreSQL. Express es el único que conoce `DATABASE_URL`, `JWT_SECRET` y `GEMINI_API_KEY`.

## 3. Requisitos funcionales

| ID | Requisito | Prioridad |
|----|-----------|-----------|
| RF-01 | Mostrar bienvenida solo en la primera instalación | Alta |
| RF-02 | Registrar usuario (email, contraseña ≥ 8, nombre) | Alta |
| RF-03 | Iniciar y cerrar sesión; persistir token de forma segura | Alta |
| RF-04 | Continuar como invitado | Alta |
| RF-05 | Preparar partida: color y dificultad | Alta |
| RF-06 | Jugar con reglas reales (`chess_controller`) | Alta |
| RF-07 | Recibir jugadas de Stockfish según dificultad | Alta |
| RF-08 | Narrar movimientos y control TTS (escuchar, detener, repetir) | Alta |
| RF-09 | Dictar movimientos por voz | Media |
| RF-10 | Consultar catálogo de lecciones | Alta |
| RF-11 | Resolver ejercicios en el dispositivo | Alta |
| RF-12 | Guardar progreso local (invitado o cuenta) | Alta |
| RF-13 | Sincronizar progreso autenticado (last-write-wins) | Media |
| RF-14 | Listar partidas y detalle de una partida propia | Alta |
| RF-15 | Ver estadísticas de partidas `FINISHED` (abandonos aparte) | Media |
| RF-16 | Ajustar contraste, texto, voz, confirmación de jugadas | Alta |
| RF-17 | Consultar al entrenador Gemini (público, con o sin cuenta) | Media |
| RF-18 | Health check del API | Alta |

## 4. Requisitos no funcionales

| ID | Requisito |
|----|-----------|
| RNF-01 | Área táctil mínima 48×52 dp; iconos Material, no emojis de UI |
| RNF-02 | Semantics y labels en español |
| RNF-03 | Tema alto contraste independiente del tablero |
| RNF-04 | Acento de identidad `#2F2C79` |
| RNF-05 | Timeout HTTP 8 s para no bloquear la sesión |
| RNF-06 | HTTPS hacia el API de producción |
| RNF-07 | Secretos solo en backend / variables de entorno |
| RNF-08 | Tests automatizados: Flutter ≥ 323, backend 82 |
| RNF-09 | Stockfish ABI: arm64-v8a, armeabi-v7a, x86_64 |

## 5. Interfaces externas

- **Usuario:** app Flutter (TalkBack compatible).
- **API:** REST JSON, prefijo `/api`.
- **Datos:** PostgreSQL (Supabase) vía Prisma 6.16.3.
- **IA:** Gemini solo desde Express `POST /api/ai/chess/coach`.

## 6. Fuera de alcance (explícito)

Ranking, XP, migrar progreso de invitado a cuenta, narración automática al abrir lecciones, URL de API hardcodeada en el código (se usa `--dart-define=API_URL`).

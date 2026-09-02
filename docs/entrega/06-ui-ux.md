# Diseño de interfaz (UI/UX)

## Prototipo interactivo

El prototipo de entrega es la **app Flutter** (APK `skaqe-1.0.0-release.apk` o `flutter run`).  
No hay proyecto Figma en el repositorio. Para un mockup en Figma: frames 1080×2400, paleta de la sección siguiente, y las pantallas listadas abajo.

## Guía de estilos (sistema de diseño)

Fuente de verdad: `mobile/lib/core/theme/app_tokens.dart` y `app_theme.dart`.

### Color — tema normal

| Token | Hex | Uso |
|-------|-----|-----|
| Accent / selectedBorder | `#2F2C79` | Botón primario, identidad |
| On accent | `#FFFFFF` | Texto sobre acento |
| Focus / oro | `#C9A227` | Foco, no identidad principal |
| Ink | `#10241A` | Títulos |
| Muted | `#3A5246` | Cuerpo |
| Surface | `#F4FAF5` | AppBar, cards |
| Background top / bottom | `#EEF5F0` / `#E8F0EA` | Fondo |
| Border | `#9BB5A4` | Contorno |

**No** usar `#0B5C3B` como identidad. El tablero mantiene sus propios colores de casilla.

### Color — alto contraste

Fondo `#FFFFFF`, texto `#000000`, borde 3 px, acento negro. El tablero no se recolorea con la paleta de identidad.

### Tipografía y táctil

- Títulos: Fraunces (o system si no hay fetch de Google Fonts en runtime).
- Cuerpo: Source Sans 3 / system.
- Escala: normal / grande / muy grande (`textScale.factor`).
- Mínimo táctil: **48 × 52**.
- Iconos: `Icons.*` de Material. Sin emojis como iconos de UI.
- Radio de botones: 12.

### Componentes

`AccessibleButton` (primary / secondary), `AccessibleTextField`, `AccessibleCard`, `MainLayout` (AppBar + contenido con ancho máx. 720).

## Mapa de pantallas

```text
Welcome (1ª vez)
    → Login (sesión / registro / invitado)
        → Home
            → Nueva partida → Partida (tablero)
            → Mis partidas → Detalle
            → Mis estadísticas (solo cuenta)
            → Aprender → Lección
            → Configuración
            → Ayuda
```

## Wireframes (baja fidelidad)

### Bienvenida / Login / Home

```text
┌─────────────────────┐  ┌─────────────────────┐  ┌─────────────────────┐
│ S'kaqe              │  │ S'kaqe              │  │ S'kaqe              │
│                     │  │ [logo]              │  │ [logo]              │
│      [logo]         │  │ Iniciar sesión      │  │ S'kaqe              │
│ Bienvenida a S'kaqe │  │ correo              │  │ Juega, aprende...   │
│ texto corto         │  │ contraseña          │  │ [Nueva partida]     │
│ [Empezar]           │  │ [Iniciar sesión]    │  │ [Aprender]          │
│                     │  │ [Crear cuenta]      │  │ [Configuración]     │
│                     │  │ [Invitado]          │  │ [Ayuda]             │
└─────────────────────┘  └─────────────────────┘  └─────────────────────┘
```

### Partida / Lección

```text
┌─────────────────────┐  ┌─────────────────────┐
│ Partida de ajedrez  │  │ Lección             │
│ [tablero 8×8]       │  │ texto del paso      │
│ estado / voz        │  │ [tablero si hay]    │
│ [Hablar] [Detener]  │  │ opciones ejercicio  │
│ [Repetir]           │  │ [Responder]         │
│ [Deshacer]          │  │ [Escuchar paso]     │
│ [Entrenador]        │  │ [Siguiente]         │
└─────────────────────┘  └─────────────────────┘
```

## Accesibilidad UX

- Labels Semantics en español (casillas, piezas, botones).
- Live regions para sesión, errores y progreso.
- Confirmación de jugadas opcional.
- TalkBack: el flujo no depende del color solo.

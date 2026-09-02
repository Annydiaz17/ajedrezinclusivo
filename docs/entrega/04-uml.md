# Diagramas UML

## Casos de uso

```mermaid
flowchart TB
  subgraph actores
    J[Jugador invitado]
    A[Jugador autenticado]
  end
  subgraph sistema[S'kaqe]
    UC1[Jugar vs Stockfish]
    UC2[Usar voz y TTS]
    UC3[Aprender lecciones]
    UC4[Configurar accesibilidad]
    UC5[Preguntar al entrenador]
    UC6[Registrarse / login]
    UC7[Ver partidas]
    UC8[Ver estadísticas]
    UC9[Sincronizar progreso]
  end
  J --> UC1
  J --> UC2
  J --> UC3
  J --> UC4
  J --> UC5
  A --> UC1
  A --> UC2
  A --> UC3
  A --> UC4
  A --> UC5
  A --> UC6
  A --> UC7
  A --> UC8
  A --> UC9
```

## Diagrama de clases (simplificado, dominio móvil)

```mermaid
classDiagram
  class AuthController {
    +status
    +login()
    +register()
    +continueAsGuest()
    +logout()
  }
  class ChessGameController {
    +tryMove()
    +undo()
    +reset()
  }
  class StockfishService {
    +initialize()
    +requestMove()
  }
  class LearningController {
    +loadCatalog()
    +saveProgress()
    +sync()
  }
  class SpeechOutputService {
    +speak()
    +stop()
    +repeatLast()
  }
  class ApiClient {
    +getJson()
    +postJson()
  }
  AuthController --> ApiClient
  ChessGameController --> StockfishService
  ChessGameController --> SpeechOutputService
  LearningController --> ApiClient
  LearningController --> SpeechOutputService
```

## Secuencia: login y partida autenticada

```mermaid
sequenceDiagram
  actor U as Usuario
  participant F as Flutter
  participant E as Express
  participant DB as PostgreSQL
  participant SF as Stockfish
  U->>F: Email y contraseña
  F->>E: POST /api/auth/login
  E->>DB: Verificar Argon2id
  E-->>F: accessToken + user
  F->>F: SecureTokenStore
  U->>F: Nueva partida e2-e4
  F->>F: chess_controller legal
  F->>E: POST /api/games/:id/moves
  E->>DB: Guardar Move
  F->>SF: Posición UCI
  SF-->>F: bestmove
  F->>F: Aplicar y narrar
```

## Secuencia: ejercicio de lección (offline-capable)

```mermaid
sequenceDiagram
  actor U as Usuario
  participant UI as LessonScreen
  participant Ev as ExerciseEvaluator
  participant Loc as SharedPreferences
  participant E as Express
  U->>UI: Elige opción y Responder
  UI->>Ev: evaluate()
  Ev-->>UI: ExerciseResult
  U->>UI: Continuar
  UI->>Loc: LessonProgress
  opt Con JWT y red
    UI->>E: PUT /api/learning/lessons/:id/progress
  end
```

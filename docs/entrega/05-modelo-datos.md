# Modelo de datos — Diagrama entidad-relación

Fuente de verdad: `backend/prisma/schema.prisma` (Prisma 6.16.3).

```mermaid
erDiagram
  User ||--o| AccessibilitySettings : tiene
  User ||--o{ Game : juega
  User ||--o{ UserLessonProgress : avanza
  Game ||--o{ Move : contiene
  Lesson ||--o{ LessonStep : ordena
  Lesson ||--o{ UserLessonProgress : recibe
  UserLessonProgress ||--o{ ExerciseAttempt : registra
  LessonStep ||--o{ ExerciseAttempt : evalúa

  User {
    uuid id PK
    string email UK
    string passwordHash
    string displayName
    datetime createdAt
  }

  AccessibilitySettings {
    uuid id PK
    uuid userId FK
    string textScale
    boolean highContrast
    boolean voiceEnabled
    string voiceSpeed
    boolean confirmMoves
    int voiceVolume
    string voicePitch
  }

  Game {
    uuid id PK
    uuid userId FK
    enum status
    enum playerColor
    enum difficulty
    enum result
    string currentFen
    int moveCount
  }

  Move {
    uuid id PK
    uuid gameId FK
    int ply
    string san
    string uci
    string fenAfter
  }

  Lesson {
    uuid id PK
    string slug UK
    string title
    enum level
    int order
    boolean isPublished
  }

  LessonStep {
    uuid id PK
    uuid lessonId FK
    int order
    enum type
    string positionFen
  }

  UserLessonProgress {
    uuid id PK
    uuid userId FK
    uuid lessonId FK
    enum status
    int currentStep
    int completedSteps
    datetime updatedAt
  }

  ExerciseAttempt {
    uuid id PK
    uuid progressId FK
    uuid stepId FK
    boolean isCorrect
  }
```

## Cardinalidades

- Un usuario: 0..1 ajustes, 0..N partidas, 0..N progresos de lección.
- Una partida: 0..N movimientos; `ply` único por partida.
- Progreso: único por par (`userId`, `lessonId`).
- Borrado de usuario: cascade a ajustes, partidas y progreso.

## Enumeraciones relevantes

- `GameStatus`: ACTIVE, FINISHED, ABANDONED  
- `GameResult`: WHITE_WIN, BLACK_WIN, DRAW  
- `LessonProgressStatus`: NOT_STARTED, IN_PROGRESS, COMPLETED  

## Lo que no está en la base

Progreso de invitado, token JWT y cola TTS: solo en el dispositivo. No hay tablas de conversación con Gemini en esta versión.

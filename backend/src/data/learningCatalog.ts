import type { LearningLevel, LessonStepType } from "../types/learning.js";

const STARTING_FEN =
  "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1";

export type CatalogStep = {
  order: number;
  type: LessonStepType;
  title: string;
  instruction: string;
  content: string;
  positionFen?: string;
  expectedFrom?: string;
  expectedTo?: string;
  explanation?: string;
};

export type CatalogLesson = {
  slug: string;
  title: string;
  description: string;
  level: LearningLevel;
  order: number;
  estimatedMinutes: number;
  isPublished: boolean;
  steps: CatalogStep[];
};

/** Contenido breve de demostración. No es el curso completo. */
export const LEARNING_CATALOG: CatalogLesson[] = [
  {
    slug: "introduccion-al-ajedrez",
    title: "Introducción al ajedrez",
    description: "Qué es el ajedrez y cuál es el objetivo de la partida.",
    level: "BEGINNER",
    order: 1,
    estimatedMinutes: 5,
    isPublished: true,
    steps: [
      {
        order: 1,
        type: "TEXT",
        title: "Qué es el ajedrez",
        instruction: "Lee esta introducción.",
        content:
          "El ajedrez es un juego de estrategia para dos personas sobre un tablero de 64 casillas.",
      },
      {
        order: 2,
        type: "EXPLANATION",
        title: "El objetivo",
        instruction: "Recuerda el objetivo de la partida.",
        content:
          "Gana quien da jaque mate al rey rival. No hace falta capturar todas las piezas.",
        explanation: "El jaque mate termina la partida de inmediato.",
      },
    ],
  },
  {
    slug: "las-piezas",
    title: "Las piezas del ajedrez",
    description: "Nombres y función de las seis piezas.",
    level: "BEGINNER",
    order: 2,
    estimatedMinutes: 8,
    isPublished: true,
    steps: [
      {
        order: 1,
        type: "TEXT",
        title: "Seis piezas",
        instruction: "Conoce las piezas.",
        content: "Hay rey, dama, torre, alfil, caballo y peón.",
      },
      {
        order: 2,
        type: "EXPLANATION",
        title: "El rey",
        instruction: "Recuerda por qué el rey es especial.",
        content: "El rey es la pieza más importante: si recibe jaque mate, la partida termina.",
        explanation: "El rey se mueve una casilla en cualquier dirección.",
      },
    ],
  },
  {
    slug: "movimiento-del-caballo",
    title: "El movimiento del caballo",
    description: "Cómo se mueve el caballo en forma de L.",
    level: "BEGINNER",
    order: 3,
    estimatedMinutes: 10,
    isPublished: true,
    steps: [
      {
        order: 1,
        type: "TEXT",
        title: "La L",
        instruction: "Lee cómo se mueve el caballo.",
        content:
          "El caballo avanza dos casillas en una dirección y una en perpendicular. Puede saltar piezas.",
      },
      {
        order: 2,
        type: "POSITION",
        title: "Posición inicial",
        instruction: "Observa el caballo de g1.",
        content: "En la posición inicial, el caballo blanco de g1 puede ir a f3 o a e2.",
        positionFen: STARTING_FEN,
      },
      {
        order: 3,
        type: "EXERCISE",
        title: "Mueve el caballo",
        instruction: "Mueve el caballo de g1 a f3.",
        content: "Indica origen y destino. La legalidad la comprueba la app, no este API.",
        positionFen: STARTING_FEN,
        expectedFrom: "g1",
        expectedTo: "f3",
        explanation: "g1 a f3 es un salto en L del caballo.",
      },
    ],
  },
];

export const UNPUBLISHED_DEMO_LESSON: CatalogLesson = {
  slug: "borrador-interno",
  title: "Borrador interno",
  description: "No debe listarse en el catálogo público.",
  level: "ADVANCED",
  order: 99,
  estimatedMinutes: 1,
  isPublished: false,
  steps: [
    {
      order: 1,
      type: "TEXT",
      title: "Borrador",
      instruction: "No publicado.",
      content: "Solo para pruebas.",
    },
  ],
};

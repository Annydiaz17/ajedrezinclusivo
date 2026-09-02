# Historias de usuario y criterios de aceptación

Formato: Como / Quiero / Para. Cada historia enlaza requisitos del SRS.

## HU-01 Bienvenida

**Como** persona que instala la app por primera vez  
**quiero** una pantalla de bienvenida con el logo de S'kaqe  
**para** entender qué es la app antes de entrar o jugar como invitado.

**Criterios de aceptación**

- Solo se muestra si no existe la marca `welcome.seen` en el dispositivo.
- El botón **Empezar** lleva a login / invitado.
- Las aperturas siguientes no muestran la bienvenida.
- **RF-01**

## HU-02 Invitado

**Como** jugadora o jugador  
**quiero** continuar sin cuenta  
**para** usar el tablero, Stockfish y la voz de inmediato.

**Criterios**

- Tras **Continuar como invitado** aparece el inicio con **Nueva partida**.
- No aparecen **Mis partidas** ni **Mis estadísticas**.
- El progreso de lecciones se guarda con clave `guest`.
- **RF-04, RF-12**

## HU-03 Cuenta

**Como** usuaria o usuario  
**quiero** registrarme e iniciar sesión  
**para** guardar partidas y progreso entre dispositivos.

**Criterios**

- Registro exige email válido, contraseña de al menos 8 caracteres y nombre.
- Login incorrecto no revela si el email existe.
- El token se guarda en almacenamiento seguro, no en SharedPreferences.
- Logout limpia la sesión local y vuelve al acceso.
- **RF-02, RF-03**

## HU-04 Partida

**Como** invitada o autenticada  
**quiero** elegir color y dificultad y jugar contra el motor  
**para** practicar ajedrez con reglas reales.

**Criterios**

- Movimientos ilegales los rechaza `chess_controller`, no Gemini.
- Stockfish responde en el dispositivo.
- Se puede deshacer y reiniciar.
- Con cuenta, los movimientos se sincronizan con el API; un fallo de red no deshace la jugada local.
- **RF-05, RF-06, RF-07, RF-14**

## HU-05 Voz

**Como** persona con discapacidad visual  
**quiero** dictar y escuchar jugadas  
**para** jugar sin depender solo de la vista.

**Criterios**

- **Escuchar** / **Detener** / **Repetir** usan el TTS encapsulado (la UI no importa `flutter_tts`).
- Si la voz está desactivada, se informa en texto y Semantics.
- Comandos de ejemplo documentados en Ayuda.
- **RF-08, RF-09, RNF-01, RNF-02**

## HU-06 Aprender

**Como** principiante  
**quiero** lecciones con ejercicios  
**para** aprender piezas y reglas.

**Criterios**

- El catálogo puede cargarse del API; sin red se usa lo ya cargado.
- Los ejercicios se evalúan en el dispositivo.
- Tras **Finalizar**, aparece **Volver a las lecciones**.
- El progreso local se restaura al reabrir.
- Con cuenta, se sincroniza sin borrar avance local si falla la red.
- **RF-10, RF-11, RF-12, RF-13**

## HU-07 Estadísticas

**Como** usuaria autenticada  
**quiero** ver un resumen de partidas terminadas  
**para** conocer victorias, derrotas y empates.

**Criterios**

- Solo JWT; el cliente no envía `userId`.
- `ACTIVE` no cuenta; `ABANDONED` no es derrota.
- Invitado no ve el botón **Mis estadísticas**.
- **RF-15**

## HU-08 Accesibilidad

**Como** usuaria  
**quiero** contraste, tamaño de texto y voz configurables  
**para** adaptar la interfaz.

**Criterios**

- Alto contraste no recolorea el tablero de identidad.
- Acento `#2F2C79` en tema normal.
- Con cuenta, los ajustes pueden sincronizarse con `/api/settings/accessibility`.
- **RF-16, RNF-03, RNF-04**

## HU-09 Entrenador

**Como** jugadora (invitada o con cuenta)  
**quiero** preguntar al entrenador  
**para** recibir una explicación en texto (y escucharla si activo TTS).

**Criterios**

- El endpoint es público.
- Gemini no valida legalidad.
- Si falta `GEMINI_API_KEY`, el API responde que no está configurado.
- **RF-17**

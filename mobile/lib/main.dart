import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Evita un fetch HTTP de fuentes en el primer frame; en el emulador
  // eso bloquea el hilo UI y puede dejar la pantalla en negro.
  GoogleFonts.config.allowRuntimeFetching = false;
  runApp(const AjedrezInclusivoApp());
}

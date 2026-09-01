import { createApp } from "./app.js";
import { env } from "./config/env.js";

const app = createApp();

if (env.geminiApiKey.trim()) {
  console.log("Gemini configurado.");
} else {
  console.log("Gemini no está configurado.");
}
if (env.databaseUrl.trim()) {
  console.log("PostgreSQL configurado.");
} else {
  console.log("PostgreSQL no está configurado.");
}
if (env.jwtSecret.trim()) {
  console.log("JWT configurado.");
} else {
  console.log("JWT no está configurado.");
}

app.listen(env.port, "0.0.0.0", () => {
  console.log(`API Ajedrez Inclusivo escuchando en http://0.0.0.0:${env.port}`);
});



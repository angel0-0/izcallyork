# Subirlo a internet

Nada de esto está publicado. Hay dos caminos:

1. **Cloudflare (juego + multijugador).** Hace falta una cuenta. Desde esta carpeta: `npx wrangler login` y luego `npx wrangler deploy`. Los archivos de `web/` salen como estáticos y cada sala vive en un Durable Object con la misma lógica que el servidor local (`sala.mjs`).
2. **GitHub Pages (solo un jugador).** Sirve los archivos de `web/`, pero no acepta WebSocket, así que no hay multijugador.

El sitio son unos 5,300 archivos (160 MB) y ninguno pasa de 25 MB, que es el máximo por archivo en Cloudflare. Revisa los límites vigentes del plan gratuito antes de publicar.

Para probar esta versión sin cuenta y sin publicar nada: `npx wrangler dev --local` desde esta carpeta, y abre http://127.0.0.1:8787. Así se comprobó con dos jugadores en la misma sala.

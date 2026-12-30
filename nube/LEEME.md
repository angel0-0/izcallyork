# Subirlo a internet

Nada de esto está publicado. Hay dos caminos:

1. **Cloudflare (juego + multijugador).** Hace falta una cuenta. Desde esta carpeta: `npx wrangler login` y luego `npx wrangler deploy`. Los archivos de `web/` salen como estáticos y cada sala vive en un Durable Object con la misma lógica que el servidor local (`sala.mjs`).
2. **GitHub Pages (solo un jugador).** Sirve los archivos de `web/`, pero no acepta WebSocket, así que no hay multijugador.

El mapa son unos 4,900 archivos y ninguno pasa de 25 MB, que es el máximo por archivo en Cloudflare. Revisa los límites vigentes del plan gratuito antes de publicar.

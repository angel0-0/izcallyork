--!strict
-- Retos: cosas por hacer que se cumplen solas y pagan una sola vez. Aquí solo está la lista; la cuenta y el pago son del servidor.
-- Nunca cambies ni reutilices el id de un reto publicado: con él se recuerda a quién ya se le pagó.
export type Reto = { id: string, nombre: string, descripcion: string, contador: string, meta: number, premio: number }

local L: { Reto } = {
	{ id = "entrega1", nombre = "Primer paquete", descripcion = "Entrega un paquete", contador = "entregas", meta = 1, premio = 50 },
	{ id = "entrega10", nombre = "Ya te conocen", descripcion = "Entrega 10 paquetes", contador = "entregas", meta = 10, premio = 250 },
	{ id = "entrega50", nombre = "Toda la colonia", descripcion = "Entrega 50 paquetes", contador = "entregas", meta = 50, premio = 1000 },
	{ id = "botin1", nombre = "Primer golpe", descripcion = "Lleva un botín a la bodega", contador = "botines", meta = 1, premio = 100 },
	{ id = "botin10", nombre = "Bodega llena", descripcion = "Lleva 10 botines a la bodega", contador = "botines", meta = 10, premio = 500 },
	{ id = "arresto1", nombre = "Primer arresto", descripcion = "Arresta a alguien con botín o estrellas", contador = "arrestos", meta = 1, premio = 100 },
	{ id = "arresto10", nombre = "Mano firme", descripcion = "Haz 10 arrestos pagados", contador = "arrestos", meta = 10, premio = 500 },
	{ id = "cajas25", nombre = "Coleccionista", descripcion = "Abre 25 cajas", contador = "cajas", meta = 25, premio = 500 },
	{ id = "auto", nombre = "Al volante", descripcion = "Maneja un auto", contador = "auto", meta = 1, premio = 50 },
	{ id = "moto", nombre = "En dos ruedas", descripcion = "Maneja una moto o motoneta", contador = "moto", meta = 1, premio = 50 },
	-- la meta va en metros sobre el piso de la calle
	{ id = "azotea", nombre = "Vista de York", descripcion = "Párate 3 segundos en una azotea de 12 metros o más", contador = "azotea", meta = 12, premio = 150 },
	{ id = "nivel8", nombre = "Vecino conocido", descripcion = "Llega al nivel 8 de ciudad", contador = "nivel", meta = 8, premio = 300 },
	{ id = "nivel18", nombre = "Leyenda de Izcalli", descripcion = "Llega al nivel 18 de ciudad", contador = "nivel", meta = 18, premio = 800 },
	{ id = "contrarreloj", nombre = "Contra el reloj", descripcion = "Termina una contrarreloj", contador = "contrarreloj", meta = 1, premio = 200 },
	{ id = "fuga1", nombre = "Barrotes flojos", descripcion = "Fúgate de galeras por la ventana", contador = "fugas", meta = 1, premio = 200 },
	{ id = "caballito30", nombre = "En una rueda", descripcion = "Haz un caballito de 30 metros", contador = "caballito", meta = 30, premio = 150 },
	{ id = "golpe1", nombre = "El golpe del día", descripcion = "Entrega el botín del golpe del día", contador = "golpes", meta = 1, premio = 400 },
	{ id = "cima1", nombre = "Más alto que Luna Parc", descripcion = "Sube a la cima de una torre de cubos", contador = "cimas", meta = 1, premio = 300 },
	{ id = "llamado5", nombre = "Mano amiga", descripcion = "Atiende 5 llamados de la calle", contador = "llamados", meta = 5, premio = 200 },
	{ id = "pedido1", nombre = "Auto pedido", descripcion = "Lleva a la bodega el auto que pidieron", contador = "pedidos", meta = 1, premio = 200 },
}

return L

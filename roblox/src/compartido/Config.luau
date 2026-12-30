--!strict
-- Números del juego. Los lee el servidor y también cada teléfono, así que aquí no va nada secreto.
-- E = studs por metro: con 3, una persona de Roblox mide lo mismo que en la versión de navegador.
local E = 3

-- AUTOS lo llena roblox/genera.mjs con lo que mide cada modelo
local AUTOS = {} --[[AUTOS]]

local Config = {
	E = E,
	DINERO_INICIAL = 300,

	-- Primera prueba: todos traen gancho prestado. En false se compra en la tienda.
	GANCHO_PRESTADO = true,
	LANZA_PRESTADO = true,

	Gravedad = 60, -- studs/s², 20 m/s²
	Camina = 15,
	Corre = 24,

	Gancho = {
		alcance = 38 * E,
		alcanceLargo = 55 * E,
		cargas = 2,
		cargasLargo = 3,
		recargaPiso = 0.95, -- cargas por segundo
		recargaAire = 0.5,
		vuela = 135 * E, -- velocidad de la punta
		jala = 37 * E,
		tope = 27 * E,
		balanceo = 15 * E,
		gravedadColgado = 0.55 * 12 * E,
		duraMax = 4.5,
	},

	-- El servidor no deja pasar de aquí (con margen por retraso de la red)
	VelMaxPie = 14 * E,
	VelMaxGancho = 40 * E,
	VelMaxAuto = 52 * E,

	Habil = {
		gancho = { nombre = "Gancho", precio = 2500 },
		cable = { nombre = "Cable largo", precio = 3500, pide = "gancho" },
	},

	Bandos = {
		Civiles = { color = 37, lema = "Encargos, deportes y carreras" },
		Barrio = { color = 21, lema = "Cuida tu cuadra", cupo = 0.4 },
		Policias = { color = 23, lema = "Persigue sin abusar", cupo = 0.3 },
	},
	CAMBIO_BANDO = 300, -- segundos de espera

	-- medidas en metros, de los modelos propios; centro = altura del chasis sobre el piso
	Autos = AUTOS,

	Lanza = { cadencia = 0.75, cargador = 3, recarga = 2.2, vel = 31, gravedad = 5, radio = 6.5, radioPropio = 5.5 },

	Robo = { min = 160, max = 320, espera = 60, dura = 240, galeras = 30, fianza = 80, premio = 200, alcance = 2.6, agarre = 2, radio = 6 },

	Caja = { precio = 250, porVez = { 1, 5 } },
	Encargo = { base = 40, porMetro = 0.55, radio = 6 * E, velMax = 32 },
}

return Config

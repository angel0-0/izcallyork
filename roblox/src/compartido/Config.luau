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
	DobleSalto = 5.5, -- studs que sube el segundo salto

	Gancho = {
		alcance = 38 * E,
		alcanceLargo = 55 * E,
		cargas = 2,
		cargasLargo = 3,
		recargaPiso = 5, -- cargas por segundo
		recargaAire = 0.45,
		vuela = 135 * E, -- velocidad de la punta
		jala = 37 * E,
		tope = 36 * E,
		balanceo = 15 * E,
		gravedadColgado = 0.55 * 12 * E,
		velMax = 46 * E, -- lo más rápido que se llega colgándose
	},

	-- El servidor no deja pasar de aquí (con margen por retraso de la red)
	VelMaxPie = 14 * E,
	VelMaxGancho = 48 * E,
	VelMaxAuto = 52 * E,

	Habil = {
		doble = { nombre = "Doble salto", precio = 1200, nivel = 8 },
		gancho = { nombre = "Gancho", precio = 2500, nivel = 18 },
		cable = { nombre = "Cable largo", precio = 3500, nivel = 35, pide = "gancho" },
		par = { nombre = "Segundo gancho", precio = 9000, nivel = 60, pide = "gancho" },
	},

	-- turbo de cualquier vehículo: niveles que se compran con dinero del juego
	Turbo = { dura = 4.5, llena = 22, masDura = 0.5, masLlena = 0.6, empuja = 1.9, tope = 1.35, precios = { 600, 1200, 2200, 3600, 5500 } },
	Mejoras = { ni = { nombre = "Turbo más grande", orden = 1 }, re = { nombre = "Turbo que se repone rápido", orden = 2 } },
	-- agarre y frenado según lo que pisa la llanta (los números de web/js/superficie.js)
	Suelos = {
		banqueta = { mu = 0.88, d = 0.015, q = 0.0002 },
		tierra = { mu = 0.62, d = 0.06, q = 0.0019, polvo = "c2a068" },
		pasto = { mu = 0.52, d = 0.1, q = 0.003, polvo = "a3a955" },
	},
	Caballito = { min = 12, porMetro = 1.2, max = 120 }, -- metros y dinero

	Bandos = {
		Civiles = { color = 37, lema = "Encargos, deportes y carreras" },
		Barrio = { color = 21, lema = "Cuida tu cuadra", cupo = 0.4 },
		Policias = { color = 23, lema = "Persigue sin abusar", cupo = 0.3 },
	},
	CAMBIO_BANDO = 300, -- segundos de espera

	-- nivel de ciudad: con estos números, unas 3 a 4 horas para el 18 y unas 10 para el 35
	Progreso = { base = 22, curva = 1.6, nivelMax = 100, rangos = { 0, 400, 1200, 3000, 7000 }, porRango = 0.08 },
	Chambas = {
		Repartidor = { nombre = "Repartidor", bando = "Civiles", rangos = { "Aprendiz", "Cumplido", "Rayo", "Relámpago", "Imparable" }, como = "Lleva paquetes" },
		Piloto = { nombre = "Piloto", bando = "Civiles", rangos = { "Novato", "Callejero", "Semipro", "Pro", "Campeón" }, como = "Termina contrarrelojes", extra = true },
		Taxista = { nombre = "Taxista", bando = "Civiles", rangos = { "Chalán", "Operador", "Ruletero", "Jefe de ruta", "Dueño de base" }, como = "Lleva pasaje en auto", extra = true },
		Asaltante = { nombre = "Asaltante", bando = "Barrio", rangos = { "Carterista", "Ratero", "Asaltante", "Profesional", "Maestro del golpe" }, como = "Lleva el botín a la bodega" },
		Patrullero = { nombre = "Patrullero", bando = "Policias", rangos = { "Cadete", "Oficial", "Oficial primero", "Sargento", "Comandante" }, como = "Arresta a quien trae botín o estrellas" },
		Mecanico = { nombre = "Mecánico", bando = "Civiles", rangos = { "Ayudante", "Oficial", "Maestro", "Afinador", "Preparador" }, como = "Repara autos descompuestos", extra = true },
		Paramedico = { nombre = "Paramédico", bando = "Civiles", rangos = { "Voluntario", "Cadete", "Titular", "Jefe de turno", "Comandante" }, como = "Atiende a quien se marea en la calle", extra = true },
		Robacarros = { nombre = "Robacarros", bando = "Barrio", rangos = { "Curioso", "Ganzúa", "Deshuesador", "Exportador", "Fantasma" }, como = "Lleva a la bodega el auto pedido", extra = true },
		Contrabandista = { nombre = "Contrabandista", bando = "Barrio", rangos = { "Mandadero", "Bodeguero", "Rutero", "Enlace", "Capo de la ruta" }, como = "Saca cajas de la bodega", extra = true },
		Transito = { nombre = "Tránsito", bando = "Policias", rangos = { "Banderero", "Agente", "Motociclista", "Supervisor", "Jefe de sector" }, como = "Multa autos mal estacionados", extra = true },
		Investigador = { nombre = "Investigador", bando = "Policias", rangos = { "Auxiliar", "Agente", "Detective", "Inspector", "Jefe" }, como = "Junta pistas en la calle", extra = true },
	},

	-- la fama de cada bando va de 0 a 100: cada 25 puntos pagan un poco más en todas sus chambas
	Fama = { porCada = 25, paga = 0.03, sube = 0.12, nombres = { Civiles = "Confianza", Barrio = "Notoriedad", Policias = "Servicio" } },

	DIA = 1200, -- segundos que dura un día completo
	Cimas = { ["Luna Parc"] = 500, ["Plaza segura"] = 250 }, -- premio diario por llegar arriba de los cubos

	-- medidas en metros, de los modelos propios; centro = altura del chasis sobre el piso
	Autos = AUTOS,

	Armas = {
		puno = { nombre = "Puños", precio = 0, orden = 1 },
		bat = { nombre = "Bat inflable", precio = 400, orden = 2 },
		chancla = { nombre = "Chancla que regresa", precio = 1500, orden = 3 },
		confeti = { nombre = "Cañón de confeti", precio = 3200, orden = 4 },
		pintura = { nombre = "Lanzapintura", precio = 5200, orden = 5 },
		lanza = { nombre = "Lanzachihuahuas", precio = 9500, orden = 6 },
	},
	Lanza = { cadencia = 0.75, cargador = 3, recarga = 2.2, vel = 31, gravedad = 5, radio = 7.5, radioPropio = 6, lejos = 40, alto = 76 },

	Robo = { min = 160, max = 320, espera = 60, dura = 240, fianza = 80, premio = 200, alcance = 2.6, agarre = 2, radio = 6 },

	-- el golpe del día: un lugar distinto cada día, paga mucho y avisa a todo el servidor
	Golpe = { min = 550, max = 850, espera = 600, dura = 6, estrellas = 4 },

	Caja = { precio = 250, porVez = { 1, 5 } },
	Encargo = { base = 40, porMetro = 0.55, radio = 6 * E, velMax = 32 },
	Trafico = { cuantos = 9, vel = 9, frena = 7, acelera = 3, mira = 13 }, -- metros y segundos
	Puntos = { encargoBase = 10, encargoPorMetro = 0.05, robo = 35, arresto = 35, arrestoPorRango = 15, repetido = 300 },
}

return Config

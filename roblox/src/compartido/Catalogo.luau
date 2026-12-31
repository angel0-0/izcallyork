--!strict
-- Cajas sorpresa: solo apariencias, solo con dinero que se gana jugando.
-- Las probabilidades van en centésimas para que sumen 100 % exacto. No cambiarlas sin que lo pida quien manda en el juego.
export type Rareza = { nombre: string, peso: number, color: Color3, regresa: number }
export type Cosa = { id: string, tipo: string, rareza: number, nombre: string, modelo: string?, color: Color3?, tinte: Color3? }

local function hex(h: string): Color3
	return Color3.fromHex(h)
end

local Rarezas: { Rareza } = {
	{ nombre = "Común", peso = 4800, color = hex("9aa3a8"), regresa = 40 },
	{ nombre = "Poco común", peso = 2638, color = hex("5fae3e"), regresa = 60 },
	{ nombre = "Raro", peso = 1900, color = hex("3f8fe0"), regresa = 90 },
	{ nombre = "Épico", peso = 400, color = hex("bb95f2"), regresa = 200 },
	{ nombre = "Legendario", peso = 180, color = hex("f7c531"), regresa = 500 },
	{ nombre = "Mítico", peso = 70, color = hex("e2442f"), regresa = 1200 },
	{ nombre = "Divino", peso = 10, color = hex("6a2fd0"), regresa = 6000 },
	{ nombre = "Milagro", peso = 2, color = hex("ffffff"), regresa = 20000 },
}

local Tipos = {
	r = { nombre = "Gorros y máscaras", texto = "Se ponen en la cabeza" },
	g = { nombre = "Ganchos", texto = "Color del cable y forma de la punta" },
	m = { nombre = "Mascotas", texto = "Camina contigo" },
	v = { nombre = "Vehículos", texto = "Pintura del auto o la moto que manejas" },
}

-- Mismos números de lista que en el navegador: lo nuevo siempre va al final
local CRUDO: { [string]: { { any } } } = {
	r = {
		{ { "Orejas de gato", "orejas", "e38fb0" }, { "Cubeta", "cubeta" }, { "Cono de obra", "cono" }, { "Gorra", "gorra", "e2442f" } },
		{ { "Casco de obra", "obra", "f7c531" }, { "Gorro tejido", "tejido", "2b86c5" }, { "Sombrero", "sombrero", "8a5a34" } },
		{ { "Audífonos", "audif" }, { "Gogles", "gogles" }, { "Máscara de luchador", "mascara", "2b86c5" } },
		{ { "Casco vikingo", "vikingo" }, { "Calaca", "calaca" } },
		{ { "Sombrero charro", "charro", "26242c" }, { "Tocado de plumas", "plumas" }, { "Corona", "corona" } },
		{ { "Cuernos de diablo", "diablo" }, { "Alebrije", "alebrije" } },
		{ { "Órbita nebulosa", "orbita" }, { "Casco espacial", "astro" } },
		{ { "Aureola", "aureola" } },
	},
	g = {
		{ { "de tendedero", "garra", "9aa3a8" }, { "destapacaños", "ventosa", "c98a4e" } },
		{ { "nopal", "nopal", "5fae3e" }, { "tenedor", "tenedor", "c9ced2" } },
		{ { "de acero azul", "ancla", "2b86c5" }, { "mano de guante", "guante", "f4efe2" } },
		{ { "uva", "garra", "bb95f2" }, { "estrella de piñata", "estrella", "e0559a" } },
		{ { "de oro", "ancla", "f7c531" }, { "garra de alebrije", "garron", "1fae9a" } },
		{ { "de lucha", "guante", "e2442f" } },
		{ { "nebulosa", "saturno", "9a3fe0" } },
		{ { "de luz", "rayo", "ffffff" } },
	},
	m = {
		{ { "Chihuahua café" }, { "Gato gris" }, { "Perro negro" } },
		{ { "Callejero" }, { "Gato naranja" }, { "Beagle" } },
		{ { "Salchicha" }, { "Gato negro" }, { "Dálmata" } },
		{ { "Pug" }, { "Gato siamés" }, { "Corgi" } },
		{ { "Husky" }, { "Gato calicó" }, { "Pastor alemán" } },
		{ { "Xoloitzcuintle" }, { "Gato esfinge" }, { "Dóberman" } },
		{ { "Gran danés nebulosa" }, { "Gato nebulosa" }, { "Salchicha nebulosa" } },
		{ { "Chihuahua de luz" }, { "Gato de luz" }, { "Pug de luz" } },
	},
	-- Pinturas lisas. Faltan las que son dibujo (franjas, flamas, cuadros...): en el navegador van después de estas en cada lista,
	-- así que los números coinciden. Al agregarlas, respetar ese orden o darle a la entrada su id = "v..".
	-- El color va con nombre y no como segundo texto: genera.mjs tomaría ese texto por un modelo.
	v = {
		{ { "gris banqueta", color = "8a9196" }, { "café de olla", color = "6b4a32" } },
		{ { "verde vocho", color = "5fae3e" }, { "verde taxi viejo", color = "1f8a5a" } },
		{ { "azul talavera", color = "1f5fd0" }, { "azul cielo", color = "6fc0f0" } },
		{ { "lavanda", color = "bb95f2" } },
		{ { "dorado quinceañera", color = "f7b81f" } },
		{ { "rojo salsa", color = "e2220f" } },
		{ { "nebulosa", color = "5a18b0" } }, -- única de su rareza: aquí va lisa, sin estrellas
		{ { "blanco puro", color = "ffffff" } },
	},
}

local Catalogo = { Rarezas = Rarezas, Tipos = Tipos, Cosas = {} :: { [string]: Cosa }, Listas = {} :: { [string]: { { Cosa } } } }

for tipo, porRareza in CRUDO do
	local L = {}
	for r, cosas in porRareza do
		L[r] = {}
		for n, c in cosas do
			local cosa: Cosa = {
				id = c.id or `{tipo}{r - 1}{n - 1}`,
				tipo = tipo,
				rareza = r,
				nombre = if tipo == "g" then `Gancho {c[1]}` elseif tipo == "v" then `Pintura {c[1]}` else c[1],
				modelo = if tipo == "m" then `m{r - 1}{n - 1}` else c[2],
				color = if tipo == "g" then hex(c[3]) elseif tipo == "v" then hex(c.color) else nil,
				tinte = if tipo == "r" and c[3] then hex(c[3]) else nil,
			}
			L[r][n] = cosa
			Catalogo.Cosas[cosa.id] = cosa
		end
	end
	Catalogo.Listas[tipo] = L
end

-- Probabilidad de cada cosa en por ciento: la de su rareza entre cuántas hay
function Catalogo.probabilidad(id: string): number
	local c = Catalogo.Cosas[id]
	if not c then
		return 0
	end
	return Rarezas[c.rareza].peso / 100 / #Catalogo.Listas[c.tipo][c.rareza]
end

-- r: entero de 1 a 10000 -> rareza
function Catalogo.rarezaDe(r: number): number
	for i, q in Rarezas do
		r -= q.peso
		if r <= 0 then
			return i
		end
	end
	return 1
end

return Catalogo

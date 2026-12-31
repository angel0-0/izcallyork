--!strict
-- Lo que se guarda de cada persona. Una sola clave por jugador, copia en memoria, guardado cada 3 minutos,
-- al salir y al cerrar el servidor. El candado evita que dos servidores escriban lo mismo.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Config = require(game:GetService("ReplicatedStorage").Compartido.Config)
local Progreso = require(game:GetService("ReplicatedStorage").Compartido.Progreso)

export type Perfil = { v: number, dinero: number, tiene: { [string]: boolean }, puesto: { [string]: string }, habil: { [string]: boolean }, bando: string, cajas: number, encargos: number, puntos: number, rangos: { [string]: number }, retos: { [string]: number }, tutorial: number, fama: { [string]: number }, cimas: { [string]: number }, mejoras: { [string]: number } }

local CANDADO = 600 -- segundos sin noticias para dar por muerto al otro servidor
local CADA = 180
local Datos = {}
local perfiles: { [Player]: Perfil } = {}
local temporal: { [Player]: boolean } = {}
local ocupado: { [Player]: boolean } = {}
local almacen: DataStore? = nil

local function nuevo(): Perfil
	return { v = 1, dinero = Config.DINERO_INICIAL, tiene = {}, puesto = {}, habil = {}, bando = "Civiles", cajas = 0, encargos = 0, puntos = 0, rangos = {}, retos = {}, tutorial = 0, fama = {}, cimas = {}, mejoras = {} }
end

local function completa(p: any): Perfil
	local base = nuevo() :: any
	if type(p) ~= "table" then
		return base
	end
	for k, v in base do
		if type(p[k]) == type(v) then
			base[k] = p[k]
		end
	end
	return base
end

local function clave(j: Player): string
	return `User_{j.UserId}`
end

-- reintenta con espera creciente y un poco de azar
local function intenta<T>(veces: number, f: () -> T): (boolean, any)
	local ok, r
	for i = 1, veces do
		ok, r = pcall(f)
		if ok then
			return true, r
		end
		if i < veces then
			task.wait(2 ^ (i - 1) + math.random())
		end
	end
	return false, r
end

-- El teléfono solo ve esto: atributos que escribe el servidor
function Datos.publica(j: Player)
	local p = perfiles[j]
	if not p then
		return
	end
	j:SetAttribute("Dinero", p.dinero)
	j:SetAttribute("Gorro", p.puesto.r or "")
	j:SetAttribute("Gancho", p.puesto.g or "")
	j:SetAttribute("Mascota", p.puesto.m or "")
	j:SetAttribute("Pintura", p.puesto.v or "")
	j:SetAttribute("TieneGancho", Config.GANCHO_PRESTADO or p.habil.gancho == true)
	j:SetAttribute("CableLargo", p.habil.cable == true)
	j:SetAttribute("DobleSalto", p.habil.doble == true)
	j:SetAttribute("DosGanchos", p.habil.par == true)
	local nivel = Progreso.nivel(p.puntos)
	j:SetAttribute("Puntos", p.puntos)
	j:SetAttribute("Nivel", nivel)
	for b in Config.Bandos :: any do
		j:SetAttribute("Fama" .. b, math.floor(p.fama[b] or 0))
	end
	for k in Config.Mejoras :: any do
		j:SetAttribute("Mejora_" .. k, p.mejoras[k] or 0)
	end
	local rango = ""
	for k, C in Config.Chambas :: any do
		j:SetAttribute("Puntos" .. k, p.rangos[k] or 0)
		if C.bando == p.bando and not C.extra then
			rango = C.rangos[Progreso.rango(p.rangos[k] or 0)]
		end
	end
	local ls = j:FindFirstChild("leaderstats")
	if ls then
		for k, v in { Dinero = p.dinero, Nivel = nivel, Rango = rango } :: { [string]: any } do
			local o = ls:FindFirstChild(k)
			if o then
				(o :: any).Value = v
			end
		end
	end
end

function Datos.de(j: Player): Perfil?
	return perfiles[j]
end

function Datos.suma(j: Player, cuanto: number)
	local p = perfiles[j]
	if p and cuanto == cuanto then
		p.dinero = math.clamp(math.floor(p.dinero + cuanto), 0, 1e9)
		Datos.publica(j)
	end
end

function Datos.cobra(j: Player, cuanto: number): boolean
	local p = perfiles[j]
	if not p or cuanto < 0 or p.dinero < cuanto then
		return false
	end
	p.dinero -= cuanto
	Datos.publica(j)
	return true
end

function Datos.carga(j: Player): (boolean, string?)
	local ajeno = false
	local ok, r = false, nil :: any
	if almacen then
		local a = almacen
		for vuelta = 1, 4 do
			ajeno = false
			ok, r = intenta(3, function()
				return (a:UpdateAsync(clave(j), function(viejo: any)
					local c = type(viejo) == "table" and viejo.candado
					if type(c) == "table" and c.job ~= game.JobId and os.time() - (c.t or 0) < CANDADO then
						ajeno = true
						return nil
					end
					ajeno = false
					local d = { perfil = completa(type(viejo) == "table" and viejo.perfil), candado = { job = game.JobId, t = os.time() } }
					return d, { j.UserId }
				end))
			end)
			if not ok or not ajeno or not j.Parent then
				break
			end
			task.wait(4 + vuelta * 2)
		end
	end
	if not j.Parent then
		if ok and not ajeno then
			perfiles[j] = completa(r and r.perfil)
			Datos.guarda(j, true)
			perfiles[j] = nil
		end
		return false, "se fue"
	end
	if ajeno then
		return false, "Tu partida sigue abierta en otro servidor. Espera un momento y vuelve a entrar."
	end
	if ok and r then
		perfiles[j] = completa(r.perfil)
	else
		-- Nunca se guarda encima de datos que no se pudieron leer
		if almacen and not RunService:IsStudio() then
			return false, "No pudimos leer tu partida. Vuelve a entrar en un momento."
		end
		perfiles[j] = nuevo()
		temporal[j] = true
	end
	return true, nil
end

function Datos.guarda(j: Player, suelta: boolean?): boolean
	local p, a = perfiles[j], almacen
	if not p or temporal[j] or not a then
		return false
	end
	while ocupado[j] do
		task.wait(0.1)
	end
	-- si salió mientras esperaba, ya se guardó: volver a escribir pondría de nuevo el candado
	if perfiles[j] ~= p or (not suelta and not j.Parent) then
		return false
	end
	ocupado[j] = true
	local mio = true
	local ok = intenta(4, function()
		return (a:UpdateAsync(clave(j), function(viejo: any)
			local c = type(viejo) == "table" and viejo.candado
			if type(c) == "table" and c.job ~= game.JobId then
				mio = false
				return nil
			end
			return { perfil = p, candado = if suelta then nil else { job = game.JobId, t = os.time() } }, { j.UserId }
		end))
	end)
	ocupado[j] = nil
	if not ok or not mio then
		warn("No se guardó", j.UserId, ok, mio)
	end
	return ok and mio
end

function Datos.olvida(j: Player)
	perfiles[j] = nil
	temporal[j] = nil
	ocupado[j] = nil
end

function Datos.inicia()
	-- Un lugar sin publicar no tiene dónde guardar: se juega con datos de prueba
	if game.GameId ~= 0 then
		local ok, a = pcall(function()
			return DataStoreService:GetDataStore("PlayerData")
		end)
		if ok then
			almacen = a
		end
	end
	task.spawn(function()
		task.wait(math.random() * CADA)
		while true do
			for _, j in Players:GetPlayers() do
				task.spawn(Datos.guarda, j)
				task.wait(0.2 + math.random() * 0.3)
			end
			task.wait(CADA)
		end
	end)
	game:BindToClose(function()
		local faltan = 0
		for _, j in Players:GetPlayers() do
			faltan += 1
			task.spawn(function()
				Datos.guarda(j, true)
				faltan -= 1
			end)
		end
		local t = os.clock()
		while faltan > 0 and os.clock() - t < 25 do
			task.wait(0.1)
		end
	end)
end

return Datos

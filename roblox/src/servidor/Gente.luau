--!strict
-- Vecinos que caminan por la banqueta. Igual que el tráfico: el servidor solo lleva la cuenta de dónde va cada quien
-- y la manda como un atributo cinco veces por segundo; cada teléfono les pone cuerpo (cliente/Taxi).
-- No existen en el mundo del servidor: no hay a quién golpear ni robar.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.Compartido.Config)
local Ruta = require(ReplicatedStorage.Compartido.Ruta)
local Zona = require(ReplicatedStorage.Compartido.Zona)

local ES = Config.E
local CUANTOS = 14
local CADA = 3.5 -- metros entre puntos del camino
local LARGO_MIN = 25 -- metros
local LADOS = { 4.5, 5.2, 3.8, 6, 3.2 } -- metros a la derecha del carril; el primero que caiga en banqueta
local HOLGURA = 0.35 -- metros: cada quien va por su derecha y así se cruzan sin estorbarse
local PACIENCIA = 6 -- segundos frente a alguien que no se quita; luego se da la vuelta

-- piezas de genera.mjs
local PISO = { Suelo = true, Banqueta = true, Calle = true, Andador = true } :: { [string]: boolean }
local TAPA = { Edificio = true, Pretil = true, Tinaco = true } :: { [string]: boolean }

type Vecino = { o: Configuration, c: Ruta.Ruta, s: number, sen: number, vel: number, va: number, lat: number, parado: number, espera: number, p: Vector3, d: Vector3 }
local L: { Vecino } = {}
local azar = Random.new()
local Gente = {}

-- el piso a cielo abierto en ese lugar y cómo se llama la pieza; nil si hay un edificio encima o no hay piso
function Gente.piso(p: Vector3): (Vector3?, string?)
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	local desde = p + Vector3.new(0, 100 * ES, 0)
	-- copas, postes, autos y personas no cuentan: se quitan y se vuelve a mirar
	for _ = 1, 10 do
		local r = Workspace:Raycast(desde, Vector3.new(0, -130 * ES, 0), rp)
		if not r or TAPA[r.Instance.Name] then
			return nil, nil
		end
		if PISO[r.Instance.Name] then
			return r.Position, r.Instance.Name
		end
		rp:AddToFilter(r.Instance)
	end
	return nil, nil
end

local function plano(d: Vector3): Vector3
	local q = Vector3.new(d.X, 0, d.Z)
	return if q.Magnitude > 1e-3 then q.Unit else Vector3.zAxis
end

-- los pedazos de banqueta que se pueden caminar junto a un carril
local function caminos(r: Ruta.Ruta, sale: { Ruta.Ruta })
	local P: { Vector3 } = {}
	local enCalle = 0 -- cuántos de los últimos puntos cayeron en el asfalto
	local previo = LADOS[1]
	local function cierra()
		for _ = 1, enCalle do
			table.remove(P)
		end
		if #P >= 2 then
			local c = Ruta.nueva(P)
			if c.largo >= LARGO_MIN * ES then
				table.insert(sale, c)
			end
		end
		P, enCalle = {}, 0
	end
	local n = 0
	for s = 0, r.largo, CADA * ES do
		n += 1
		if n % 40 == 0 then
			task.wait() -- son muchos rayos: se reparten para no trabar el arranque
		end
		local p, d = Ruta.en(r, s)
		local ad = plano(d)
		local lado = ad:Cross(Vector3.yAxis)
		local q: Vector3?, nombre: string? = nil, nil
		for i = 0, #LADOS do
			local k = if i == 0 then previo else LADOS[i]
			local f, cual = Gente.piso(p + lado * k * ES)
			if f and cual == "Banqueta" then
				q, nombre, previo = f, cual, k
				break
			elseif f and (not q or (nombre == "Calle" and cual ~= "Calle")) then
				q, nombre = f, cual
			end
		end
		if not q then
			cierra()
			continue
		end
		local calle = nombre == "Calle"
		if #P == 0 then
			if not calle then
				table.insert(P, q)
			end
			continue
		end
		local u = P[#P]
		local t = q - u
		if t:Dot(ad) < 1 * ES then
			continue -- por dentro de una vuelta los puntos se amontonan
		end
		local muro = Workspace:Raycast(u + Vector3.new(0, 1.2 * ES, 0), t)
		if t.Magnitude > 9 * ES or math.abs(t.Y) > 1.2 * ES or (muro and TAPA[muro.Instance.Name]) then
			cierra()
			if not calle then
				table.insert(P, q)
			end
			continue
		end
		-- cruzar una calle está bien; caminar a media calle, no
		enCalle = if calle then enCalle + 1 else 0
		table.insert(P, q)
		if enCalle > 4 then
			cierra()
		end
	end
	cierra()
end

local function pon(v: Vecino)
	local p, d = Ruta.en(v.c, v.s)
	v.d = plano(d)
	v.p = p + v.d:Cross(Vector3.yAxis) * v.lat * ES
	v.o:SetAttribute("P", v.p)
end

local function paso(dt: number)
	local estorbos: { { p: Vector3, r: number } } = {}
	for _, j in Players:GetPlayers() do
		local c = j.Character
		local r = c and c:FindFirstChild("HumanoidRootPart")
		local h = c and c:FindFirstChildOfClass("Humanoid")
		if r and r:IsA("BasePart") then
			-- en un vehículo estorba más
			table.insert(estorbos, { p = r.Position, r = (if h and h.SeatPart then 3 else 1.1) * ES })
		end
	end
	for _, v in L do
		if v.espera > 0 then
			v.espera -= dt
			v.va = 0
			continue
		end
		local d = v.d * v.sen
		local va, tapado = v.vel, false
		for _, e in estorbos do
			local q = e.p - v.p
			if math.abs(q.Y) < 3 * ES then
				local frente = q:Dot(d)
				if frente > 0 and frente < e.r + 1.2 * ES and math.abs(q:Dot(d:Cross(Vector3.yAxis))) < e.r then
					va, tapado = 0, true
					break
				end
			end
		end
		if tapado then
			v.parado += dt
			if v.parado > PACIENCIA then
				v.sen, v.parado = -v.sen, 0
			end
		else
			v.parado = 0
			-- a quien va adelante en el mismo sentido no se le encima
			for _, b in L do
				if b ~= v and b.c == v.c and b.sen == v.sen then
					local q = (b.s - v.s) * v.sen
					if q > 0 and q < 1.8 * ES then
						va = math.min(va, b.va * 0.9)
					end
				end
			end
		end
		v.va = va
		if va <= 0.01 then
			continue
		end
		v.s += va * v.sen * ES * dt
		if v.s <= 0 or v.s >= v.c.largo then
			v.s = math.clamp(v.s, 0, v.c.largo)
			v.sen, v.espera = -v.sen, azar:NextNumber(1, 4)
		end
		v.lat += math.clamp(HOLGURA * v.sen - v.lat, -0.8 * dt, 0.8 * dt)
		pon(v)
	end
end

local function puebla(f: Folder)
	local C: { Ruta.Ruta } = {}
	for _, p in Zona.rutas :: { { Vector3 } } do
		if #p >= 2 then
			caminos(Ruta.nueva(p), C)
		end
	end
	table.sort(C, function(a, b)
		return a.largo > b.largo
	end)
	-- primero uno en cada camino, luego otra vuelta en los que tengan lugar
	for vuelta = 1, CUANTOS do
		for _, c in C do
			if #L >= CUANTOS then
				return
			end
			if vuelta > 1 and c.largo < vuelta * 20 * ES then
				continue
			end
			local o = Instance.new("Configuration")
			o.Name = "Vecino" .. (#L + 1)
			o:SetAttribute("N", azar:NextInteger(1, 1e6)) -- de aquí sale su ropa, igual en todos los teléfonos
			local sen = if azar:NextNumber() < 0.5 then 1 else -1
			local v: Vecino = { o = o, c = c, s = c.largo * azar:NextNumber(0.05, 0.95), sen = sen, vel = azar:NextNumber(1.1, 1.6), va = 0, lat = HOLGURA * sen, parado = 0, espera = 0, p = Vector3.zero, d = Vector3.zAxis }
			pon(v)
			o.Parent = f
			table.insert(L, v)
		end
	end
end

function Gente.inicia()
	local f = Instance.new("Folder")
	f.Name = "Gente"
	f.Parent = ReplicatedStorage
	task.spawn(function()
		puebla(f)
		local antes = os.clock()
		while #L > 0 do
			task.wait(0.2)
			local h = os.clock()
			-- sin nadie en el servidor no hay para quién caminar
			if #Players:GetPlayers() > 0 then
				paso(math.min(h - antes, 0.5))
			end
			antes = h
		end
	end)
end

return Gente

--!strict
-- Zonas con nombre, plaza segura, aparición lejos de rivales y el tutorial de quien entra por primera vez.
-- Armas requiere este módulo: aquí no se requiere Armas ni nada que la use.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.Compartido.Config)
local Zona = require(ReplicatedStorage.Compartido.Zona)
local Tutorial = require(ReplicatedStorage.Compartido.Tutorial)
local Datos = require(script.Parent.Datos)
local Aviso: RemoteEvent = ReplicatedStorage.Remotos.Aviso

local ES = Config.E
local CADA = 0.25
local PLAZA = 28 * ES
local LEJOS = 60 * ES -- nadie aparece más cerca que esto de un rival
local HOLGURA = 2 * ES -- para salir de una zona hay que alejarse un poco más: así el nombre no parpadea en la orilla
local RIVAL: { [string]: string } = { Policias = "Barrio", Barrio = "Policias" }

type Lugar = { nombre: string, centro: Vector3, radio: number, holgura: number }
type Avance = { pos: Vector3?, t: number, camino: number, entregas: number, arriba: number }

local Zonas = {}
local plaza: Vector3? = nil
local zonas: { Lugar } = {}
local casas: { [string]: { CFrame } } = {}
local avance: { [Player]: Avance } = {}
local piso: RaycastParams? = nil
local azar = Random.new()

local function raiz(j: Player): (BasePart?, Humanoid?)
	local c = j.Character
	local r = c and c:FindFirstChild("HumanoidRootPart")
	local h = c and c:FindFirstChildOfClass("Humanoid")
	if r and r:IsA("BasePart") and h and h.Health > 0 then
		return r, h
	end
	return nil, nil
end

local function plano(a: Vector3, b: Vector3): number
	local x, z = a.X - b.X, a.Z - b.Z
	return math.sqrt(x * x + z * z)
end

-- ---------- plaza segura ----------
local function enPlaza(j: Player): boolean
	local c = j.Character
	local r = c and c:FindFirstChild("HumanoidRootPart")
	return plaza ~= nil and r ~= nil and r:IsA("BasePart") and plano(r.Position, plaza) <= PLAZA
end

local function buscado(j: Player): boolean
	local b = j:GetAttribute("Buscado")
	return b ~= nil and b ~= false and b ~= 0
end

-- ¿a esta persona la protege la plaza?
function Zonas.segura(j: Player): boolean
	return not buscado(j) and enPlaza(j)
end

-- ¿la plaza impide que a le pegue a b? Vale si cualquiera de los dos está adentro: tampoco se tira de adentro hacia afuera
function Zonas.paz(a: Player, b: Player): boolean
	return not buscado(b) and (enPlaza(b) or enPlaza(a))
end

-- ---------- aparición ----------
local function rivales(j: Player): { Vector3 }
	local sale: { Vector3 } = {}
	local otro = if j.Team then RIVAL[j.Team.Name] else nil
	if otro then
		for _, q in Players:GetPlayers() do
			if q ~= j and q.Team and q.Team.Name == otro and q:GetAttribute("Preso") == nil then
				local r = raiz(q)
				if r then
					table.insert(sale, r.Position)
				end
			end
		end
	end
	return sale
end

local function masCerca(p: Vector3, L: { Vector3 }): number
	local m = math.huge
	for _, q in L do
		m = math.min(m, plano(p, q))
	end
	return m
end

-- Dónde debe aparecer. nil: se queda donde lo puso Roblox (Civiles, o no hay rivales).
function Zonas.lugar(j: Player): CFrame?
	local L = if j.Team then casas[j.Team.Name] else nil
	local R = rivales(j)
	if not L or #L == 0 or #R == 0 then
		return nil
	end
	local mejor, d = L[1], -1
	for _, a in L do
		local q = masCerca(a.Position, R)
		if q > d then
			mejor, d = a, q
		end
	end
	if d >= LEJOS then
		-- un poco al azar, para no caer encima de otra persona
		return mejor * CFrame.new(azar:NextNumber(-2.5, 2.5), 4.5, azar:NextNumber(-2.5, 2.5))
	end
	-- las tres están juntas: con un rival en la puerta ninguna sirve. Se usa la banqueta de entrega más cercana a la casa
	-- que sí quede lejos; si no hay, la más lejana de todas.
	local cerca: Vector3?, dCasa = nil, math.huge
	local lejana: Vector3?, dLejana = nil, d
	for _, p in Zona.entregas :: { Vector3 } do
		local q = masCerca(p, R)
		local casa = plano(p, mejor.Position)
		if q >= LEJOS and casa < dCasa then
			cerca, dCasa = p, casa
		end
		if q > dLejana then
			lejana, dLejana = p, q
		end
	end
	local p = cerca or lejana
	return if p then CFrame.new(p + Vector3.new(0, 5, 0)) else mejor * CFrame.new(0, 4.5, 0)
end

-- ---------- nombre de la zona ----------
local function nombra(j: Player)
	local r = raiz(j)
	local antes = j:GetAttribute("Zona")
	local ahora = ""
	if r and j:GetAttribute("Preso") == nil then
		for _, z in zonas do
			if plano(r.Position, z.centro) <= z.radio + (if antes == z.nombre then z.holgura else 0) then
				ahora = z.nombre
				break
			end
		end
	end
	if antes ~= ahora then
		j:SetAttribute("Zona", ahora)
	end
end

-- ---------- tutorial ----------
local function cumplidos(p: any): number
	return if type(p.tutorial) == "number" then p.tutorial else 0
end

local function ensena(j: Player, n: number)
	-- el teléfono ve el paso en el que va (1 a 5) o nada
	local v = if n < #Tutorial.lista then n + 1 else nil
	if j:GetAttribute("Tutorial") ~= v then
		j:SetAttribute("Tutorial", v)
	end
end

local function paga(j: Player, p: any)
	-- primero la marca y luego el dinero, sin esperas en medio: los dos se guardan juntos
	p.tutorial = Tutorial.TERMINADO
	ensena(j, Tutorial.TERMINADO)
	Datos.suma(j, Tutorial.PREMIO)
	Aviso:FireClient(j, `¡Terminaste el tutorial! +${Tutorial.PREMIO}`)
end

-- metros entre el suelo y donde está de pie; 0 si no está de pie en algo
local function altura(c: Model, r: BasePart): number
	local q = piso
	if not q then
		return 0
	end
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = { c }
	rp.RespectCanCollide = true
	local pie = Workspace:Raycast(r.Position, Vector3.new(0, -5, 0), rp)
	-- el segundo rayo solo ve el suelo, así que atraviesa edificios y autos
	local abajo = pie and Workspace:Raycast(pie.Position + Vector3.new(0, 1, 0), Vector3.new(0, -2000, 0), q)
	return if pie and abajo then (pie.Position.Y - abajo.Position.Y) / ES else 0
end

local MIDE: { [string]: (Player, Avance, any, BasePart, Humanoid) -> boolean } = {
	camina = function(_, a, _, r, h)
		local ya = os.clock()
		if h.SeatPart then
			a.pos = nil
			return false
		end
		if a.pos then
			local d = plano(r.Position, a.pos)
			-- un salto de lugar (aparecer, que lo regresen) no es caminar
			if d > 0.3 and d <= Config.VelMaxPie * 1.25 * math.max(ya - a.t, CADA) then
				a.camino += d
			end
		end
		a.pos, a.t = r.Position, ya
		return a.camino >= Tutorial.PASEO * ES
	end,
	toma = function(j)
		return j:GetAttribute("Destino") ~= nil
	end,
	entrega = function(_, a, p)
		return p.encargos > a.entregas
	end,
	vehiculo = function(_, _, _, _, h)
		local m = h.SeatPart and h.SeatPart.Parent
		return m ~= nil and m:GetAttribute("Tipo") ~= nil
	end,
	alto = function(j, a, _, r, h)
		local c = r.Parent
		if h.SeatPart or j:GetAttribute("Preso") ~= nil or not c or not c:IsA("Model") then
			a.arriba = 0
			return false
		end
		if c:GetAttribute("Ancla") ~= nil then
			return true -- lo pone el servidor después de revisar el gancho
		end
		-- dos revisiones seguidas: pasar volando no cuenta
		a.arriba = if altura(c, r) > Tutorial.ALTO then a.arriba + 1 else 0
		return a.arriba >= 2
	end,
}

local function revisa(j: Player)
	local p = Datos.de(j) :: any
	if not p or not j.Parent then
		return
	end
	local n = cumplidos(p)
	local a = avance[j]
	if not a then
		a = { pos = nil, t = 0, camino = 0, entregas = p.encargos, arriba = 0 }
		avance[j] = a
		-- quien ya jugaba antes de que hubiera tutorial no lo necesita
		if n == 0 and (p.encargos > 0 or p.puntos > 0 or p.cajas > 0) then
			n = Tutorial.TERMINADO
			p.tutorial = n
		end
	end
	if n >= Tutorial.TERMINADO then
		return ensena(j, n)
	end
	local paso = Tutorial.lista[n + 1]
	if not paso then
		return paga(j, p)
	end
	ensena(j, n)
	local r, h = raiz(j)
	if not r or not h then
		a.pos, a.arriba = nil, 0
		return
	end
	if MIDE[paso.id](j, a, p, r, h) then
		n += 1
		p.tutorial = n
		a.entregas = p.encargos
		if n >= #Tutorial.lista then
			paga(j, p)
		else
			ensena(j, n)
		end
	end
end

-- botón "Saltar tutorial" (Pide "tutorial"): no paga y no vuelve a salir
function Zonas.salta(j: Player): (boolean, string?)
	local p = Datos.de(j) :: any
	if not p then
		return false, "Todavía se está cargando tu partida."
	end
	p.tutorial = Tutorial.TERMINADO
	ensena(j, Tutorial.TERMINADO)
	return true, nil
end

function Zonas.sale(j: Player)
	avance[j] = nil
end

-- ---------- arranque ----------
-- el centro del rectángulo que cubre las apariciones: con el promedio, una de las tres quedaba fuera de la plaza
local function centro(L: { CFrame }): Vector3?
	if #L == 0 then
		return nil
	end
	local a, b = L[1].Position, L[1].Position
	for _, c in L do
		a, b = a:Min(c.Position), b:Max(c.Position)
	end
	return (a + b) / 2
end

function Zonas.inicia()
	for n in Config.Bandos :: any do
		casas[n] = {}
	end
	for _, o in Workspace:GetDescendants() do
		if o:IsA("SpawnLocation") then
			local L = casas[(string.gsub(o.Name, "^Aparece", ""))]
			if L then
				table.insert(L, o.CFrame)
			end
		end
	end
	plaza = centro(casas.Civiles or {})
	local comandancia = centro(casas.Policias or {})
	local caja = Workspace:FindFirstChild("CajaFuerte", true)
	if plaza then
		-- sin holgura: el nombre dice exactamente hasta dónde protege
		table.insert(zonas, { nombre = "Plaza segura", centro = plaza, radio = PLAZA, holgura = 0 })
	else
		warn("Zonas: no hay ApareceCiviles, no habrá plaza segura")
	end
	table.insert(zonas, { nombre = "Bodega", centro = Zona.bodega, radio = 15 * ES, holgura = HOLGURA })
	if comandancia then
		table.insert(zonas, { nombre = "Comandancia", centro = comandancia, radio = 25 * ES, holgura = HOLGURA })
	end
	if caja and caja:IsA("BasePart") then
		table.insert(zonas, { nombre = "Luna Parc", centro = caja.Position, radio = 25 * ES, holgura = HOLGURA })
	end
	local ciudad = Workspace:FindFirstChild("Ciudad")
	local suelo = ciudad and ciudad:FindFirstChild("Suelo")
	if suelo then
		local q = RaycastParams.new()
		q.FilterType = Enum.RaycastFilterType.Include
		q.FilterDescendantsInstances = { suelo }
		piso = q
	else
		warn("Zonas: no está Ciudad.Suelo, el último paso del tutorial solo se cumple con el gancho")
	end
	task.spawn(function()
		while true do
			task.wait(CADA)
			for _, j in Players:GetPlayers() do
				-- un error con una persona no debe parar la revisión de las demás
				local ok, e = pcall(function()
					nombra(j)
					revisa(j)
				end)
				if not ok then
					warn("Zonas:", e)
				end
			end
		end
	end)
end

return Zonas

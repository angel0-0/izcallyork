--!strict
-- Contrarreloj en vehículo, la chamba de Piloto. El servidor pone los puntos, mide el tiempo, vigila la velocidad y paga;
-- el teléfono solo dibuja el siguiente punto (cliente/Carreras).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.Compartido.Config)
local Zona = require(ReplicatedStorage.Compartido.Zona)
local Progreso = require(ReplicatedStorage.Compartido.Progreso)
local Ruta = require(ReplicatedStorage.Compartido.Ruta)
local Datos = require(script.Parent.Datos)
local Rangos = require(script.Parent.Rangos)
local Retos = require(script.Parent.Retos)
local Aviso: RemoteEvent = ReplicatedStorage.Remotos.Aviso

local ES = Config.E
local ARRANQUE = 25 -- metros desde el inicio del recorrido
local CADA = 45 -- metros entre puntos
local RADIO = 9 * ES
local AL_LADO = 3.2 -- metros del carril al poste: el tráfico pasa libre y desde el auto se alcanza
local DISTANCIA = 14 -- studs
local ESPERA = 60 -- segundos entre dos pagos del mismo recorrido
local PAGA_MIN, PAGA_MAX = 60, 140
local PUNTOS = 25
-- metros por segundo de promedio: con BUENA se paga completo, con LENTA se acaba el tiempo
local BUENA, LENTA = 16, 6
local VEL_MAX = Config.VelMaxAuto * 1.15 -- margen por retraso de la red
local COLCHON = 1.5 -- segundos de atraso de la red que se perdonan

type Pista = { n: number, puntos: { Vector3 }, m: number, limite: number }
type Vuelta = { pista: Pista, sig: number, t: number, asiento: VehicleSeat, antes: Vector3, visto: number, credito: number }
local V: { [Player]: Vuelta } = {}
-- por UserId, para que salir y volver a entrar no quite la espera
local pagado: { [string]: number } = {}
local Carreras = {}
local pistas: { [number]: Pista } = {}

local function quita(j: Player)
	V[j] = nil
	j:SetAttribute("Carrera", nil)
	j:SetAttribute("CarreraN", nil)
	j:SetAttribute("CarreraT", nil)
end

local function volante(j: Player): VehicleSeat?
	local c = j.Character
	local h = c and c:FindFirstChildOfClass("Humanoid")
	local s = h and h.Health > 0 and h.SeatPart
	if s and s:IsA("VehicleSeat") and s.Name == "Volante" then
		return s
	end
	return nil
end

local function muestra(j: Player, v: Vuelta)
	j:SetAttribute("CarreraN", `{v.sig}/{#v.pista.puntos}`)
	j:SetAttribute("Carrera", v.pista.puntos[v.sig])
end

local function toma(j: Player, pista: Pista)
	if not Datos.de(j) then
		return
	end
	if V[j] then
		quita(j)
		Aviso:FireClient(j, "Dejaste la carrera.")
		return
	end
	if j:GetAttribute("Destino") ~= nil then
		Aviso:FireClient(j, "Primero entrega el paquete.")
		return
	end
	if j:GetAttribute("Pasaje") then
		Aviso:FireClient(j, "Primero deja a tu pasaje.")
		return
	end
	local s = volante(j)
	if not s then
		Aviso:FireClient(j, "Para correr, llega manejando.")
		return
	end
	local ultimo = pagado[`{j.UserId}/{pista.n}`]
	local falta = if ultimo then ESPERA - (os.clock() - ultimo) else 0
	if falta > 0 then
		Aviso:FireClient(j, `Este recorrido se abre otra vez en {math.ceil(falta)} s.`)
		return
	end
	local ya = os.clock()
	local v: Vuelta = { pista = pista, sig = 1, t = ya, asiento = s, antes = s.Position, visto = ya, credito = VEL_MAX * COLCHON }
	V[j] = v
	j:SetAttribute("CarreraT", Workspace:GetServerTimeNow())
	muestra(j, v)
	Aviso:FireClient(j, `¡Arranca! {math.floor(pista.m)} m en menos de {math.floor(pista.limite)} s`)
end

local function llega(j: Player, v: Vuelta, seg: number)
	quita(j)
	if v.pista.m * ES / math.max(seg, 0.1) > Config.VelMaxAuto then
		Aviso:FireClient(j, "Ibas más rápido de lo que se puede: no cuenta.")
		return
	end
	local ideal = v.pista.m / BUENA
	local parte = math.clamp((v.pista.limite - seg) / (v.pista.limite - ideal), 0, 1)
	local paga = math.floor((PAGA_MIN + (PAGA_MAX - PAGA_MIN) * parte) * Rangos.extra(j, "Piloto"))
	pagado[`{j.UserId}/{v.pista.n}`] = os.clock()
	Datos.suma(j, paga)
	Retos.suma(j, "contrarreloj")
	Aviso:FireClient(j, string.format("¡Meta en %.1f s! +$%d", seg, paga))
	Rangos.gana(j, "Piloto", PUNTOS)
end

local function revisa(j: Player, v: Vuelta)
	local ya = os.clock()
	if volante(j) ~= v.asiento then
		quita(j)
		Aviso:FireClient(j, "Te bajaste: se acabó la carrera.")
		return
	end
	local seg = ya - v.t
	if seg > v.pista.limite then
		quita(j)
		Aviso:FireClient(j, "Se acabó el tiempo.")
		return
	end
	-- la posición llega a saltitos por la red: cada segundo da crédito para avanzar, y se guarda un poco
	local p = v.asiento.Position
	v.credito = math.min(v.credito + VEL_MAX * (ya - v.visto), VEL_MAX * COLCHON) - (p - v.antes).Magnitude
	v.antes, v.visto = p, ya
	if not (v.credito >= 0) then -- así también cae una posición inválida (NaN)
		quita(j)
		Aviso:FireClient(j, "Ibas más rápido de lo que se puede: no cuenta.")
		return
	end
	local d = p - v.pista.puntos[v.sig]
	if Vector3.new(d.X, d.Y * 0.4, d.Z).Magnitude < RADIO then
		if v.sig >= #v.pista.puntos then
			llega(j, v, seg)
		else
			v.sig += 1
			muestra(j, v)
		end
	end
end

local function arranque(n: number, r: Ruta.Ruta, f: Folder)
	local s0, fin = ARRANQUE * ES, r.largo - 8 * ES
	local cuantos = math.max(2, math.floor((fin - s0) / (CADA * ES) + 0.5))
	local puntos: { Vector3 } = {}
	for i = 1, cuantos do
		local p = Ruta.en(r, s0 + (fin - s0) * i / cuantos)
		table.insert(puntos, p)
	end
	local m = (fin - s0) / ES
	local pista: Pista = { n = n, puntos = puntos, m = m, limite = m / LENTA + 10 }

	pistas[n] = pista

	-- a la derecha de quien avanza, del lado de la banqueta
	local p0, d0 = Ruta.en(r, s0)
	local plano = Vector3.new(d0.X, 0, d0.Z)
	local lado = if plano.Magnitude > 1e-3 then plano.Unit:Cross(Vector3.yAxis) else Vector3.xAxis
	local o = Instance.new("Part")
	o.Name = "Arranque" .. n
	o.Size = Vector3.new(1.2, 9, 1.2)
	o.Position = p0 + lado * AL_LADO * ES + Vector3.new(0, 4, 0)
	o.Anchored, o.CanCollide, o.CanTouch, o.CanQuery, o.CastShadow = true, false, false, false, false
	o.Material, o.Color = Enum.Material.Neon, Color3.fromHex("f7c531")
	local pr = Instance.new("ProximityPrompt")
	pr.KeyboardKeyCode = Enum.KeyCode.F
	pr.Name, pr.ActionText, pr.ObjectText = "Correr", "Correr", "Contrarreloj"
	pr.HoldDuration, pr.MaxActivationDistance, pr.RequiresLineOfSight = 0.25, DISTANCIA, false
	pr.Parent = o
	o.Parent = f
	pr.Triggered:Connect(function(j)
		local c = j.Character
		local h = c and c:FindFirstChild("HumanoidRootPart")
		-- el aviso de cercanía lo dispara el teléfono: se vuelve a medir aquí
		if h and h:IsA("BasePart") and (h.Position - o.Position).Magnitude < DISTANCIA + 8 then
			toma(j, pista)
		end
	end)
end

-- arranca el recorrido n (también lo usa roblox/pruebas)
function Carreras.toma(j: Player, n: number)
	local p = pistas[n]
	if p then
		toma(j, p)
	end
end

function Carreras.sale(j: Player)
	quita(j)
end

function Carreras.inicia()
	local rutas: { Ruta.Ruta } = {}
	for _, p in Zona.rutas :: { { Vector3 } } do
		table.insert(rutas, Ruta.nueva(p))
	end
	-- el recorrido más largo, y el que empieza más lejos de él
	local a, b = 0, 0
	for i, r in rutas do
		if r.largo > 120 * ES and (a == 0 or r.largo > rutas[a].largo) then
			a = i
		end
	end
	if a == 0 then
		return
	end
	local pa = Ruta.en(rutas[a], ARRANQUE * ES)
	local lejos = 20 * ES -- más cerca que esto, los dos postes se confunden
	for i, r in rutas do
		local p = Ruta.en(r, ARRANQUE * ES)
		local d = (p - pa).Magnitude
		if i ~= a and r.largo > 120 * ES and d > lejos then
			b, lejos = i, d
		end
	end
	local f = Instance.new("Folder")
	f.Name = "Carreras"
	arranque(a, rutas[a], f)
	if b ~= 0 then
		arranque(b, rutas[b], f)
	end
	f.Parent = Workspace
	Players.PlayerRemoving:Connect(quita)
	task.spawn(function()
		while true do
			task.wait(0.1)
			for j, v in V do
				local ok, e = pcall(revisa, j, v)
				if not ok then
					quita(j)
					warn("Carreras:", e)
				end
			end
		end
	end)
end

return Carreras

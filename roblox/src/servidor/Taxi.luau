--!strict
-- Chamba de Taxista: pasajeros que esperan junto a la banqueta. El servidor decide quién espera, quién sube, a dónde va,
-- vigila la velocidad, cuenta los golpes y paga; el teléfono solo dibuja (cliente/Taxi).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.Compartido.Config)
local Zona = require(ReplicatedStorage.Compartido.Zona)
local Progreso = require(ReplicatedStorage.Compartido.Progreso)
local Datos = require(script.Parent.Datos)
local Rangos = require(script.Parent.Rangos)
local Gente = require(script.Parent.Gente)
local Aviso: RemoteEvent = ReplicatedStorage.Remotos.Aviso

local ES = Config.E
local MIN, MAX = 3, 5 -- cuántos esperan a la vez
local SUBE = 7 * ES
local BAJA = 9 * ES -- un poco más, para alcanzar desde el otro carril (cliente/Taxi usa el mismo número)
local LEJOS = 100 * ES
local QUIETO = 1.5 -- metros por segundo
local DETENIDO = 1 -- segundos
local REGRESA = 15 -- segundos para volver al auto
local VEL_MAX = Config.VelMaxAuto * 1.15 -- margen por retraso de la red
local COLCHON = 1.5 -- segundos de atraso de la red que se perdonan
local BUENA = 8 -- metros por segundo en línea recta para cobrar casi todo el bono de tiempo
local BONO_MAX, PROPINA = 0.35, 0.25 -- juntos, lo mismo que el bono de un encargo
local POR_GOLPE = 0.09
local GOLPE = 5.5 -- metros por segundo que cambian de un jalón; frenar a fondo no llega ni a la mitad

type Espera = { o: Configuration, p: Vector3, n: number }
type Freno = { p: Vector3, t: number }
type Viaje = {
	a: Vector3, m: number, n: number, t: number, asiento: VehicleSeat,
	antes: Vector3, visto: number, credito: number,
	freno: Freno?, vel: Vector3, golpes: number, golpeT: number, fuera: number?,
}
local V: { [Player]: Viaje } = {}
local S: { [Player]: { e: Espera, freno: Freno, dicho: boolean } } = {} -- quién se está deteniendo junto a un pasajero
local E: { Espera } = {}
local lugares: { Vector3 } = {}
local azar = Random.new()
local carpeta: Folder
local Taxi = {}

local function quita(j: Player)
	V[j] = nil
	S[j] = nil
	j:SetAttribute("Pasaje", nil)
	j:SetAttribute("PasajeT", nil)
	j:SetAttribute("PasajeG", nil)
end

-- el volante que lleva, y si ese vehículo es de cuatro ruedas
local function volante(j: Player): (VehicleSeat?, boolean)
	local c = j.Character
	local h = c and c:FindFirstChildOfClass("Humanoid")
	local s = h and h.Health > 0 and h.SeatPart
	if s and s:IsA("VehicleSeat") and s.Name == "Volante" and s.Parent then
		local F = (Config.Autos :: any)[s.Parent:GetAttribute("Tipo")]
		return s, F ~= nil and not F.moto
	end
	return nil, false
end

local function entre(a: Vector3, b: Vector3): number
	local d = a - b
	return Vector3.new(d.X, d.Y * 0.4, d.Z).Magnitude
end

-- Lleva un segundo casi sin moverse. Se mide con la posición, que es lo que se vigila, y no con la velocidad que diga el teléfono.
local function detenido(f: Freno, p: Vector3, ya: number): boolean
	local t = ya - f.t
	if (p - f.p).Magnitude > QUIETO * ES * math.min(t, DETENIDO) + 0.6 then
		f.p, f.t = p, ya
		return false
	end
	return t >= DETENIDO
end

local function persona(nombre: string, p: Vector3, n: number, baja: boolean): Configuration
	local o = Instance.new("Configuration")
	o.Name = nombre
	o:SetAttribute("N", n) -- de aquí sale su ropa, igual en todos los teléfonos
	o:SetAttribute("Baja", if baja then true else nil)
	o:SetAttribute("P", p)
	o.Parent = carpeta
	return o
end

local function ocupado(p: Vector3): boolean
	for _, e in E do
		if (e.p - p).Magnitude < 1 then
			return true
		end
	end
	return false
end

local function llama()
	local libres: { Vector3 }, solos: { Vector3 } = {}, {}
	for _, p in lugares do
		local va = ocupado(p)
		for _, v in V do
			va = va or (v.a - p).Magnitude < 1
		end
		if va then
			continue
		end
		table.insert(libres, p)
		-- mejor donde nadie lo vea aparecer de la nada
		local solo = true
		for _, j in Players:GetPlayers() do
			local r = j.Character and j.Character:FindFirstChild("HumanoidRootPart")
			solo = solo and not (r and r:IsA("BasePart") and (r.Position - p).Magnitude < 30 * ES)
		end
		if solo then
			table.insert(solos, p)
		end
	end
	local de = if #solos > 0 then solos else libres
	if #de == 0 then
		return
	end
	local p, n = de[azar:NextInteger(1, #de)], azar:NextInteger(1, 1e6)
	table.insert(E, { o = persona("Pasajero", p, n, false), p = p, n = n })
end

local function destino(desde: Vector3): Vector3?
	local L: { Vector3 } = {}
	for _, p in lugares do
		if (p - desde).Magnitude > LEJOS and not ocupado(p) then
			table.insert(L, p)
		end
	end
	return if #L > 0 then L[azar:NextInteger(1, #L)] else nil
end

local function sube(j: Player, s: VehicleSeat, e: Espera)
	local i = table.find(E, e)
	local a = destino(e.p)
	if not i or not a then
		return
	end
	table.remove(E, i)
	e.o:Destroy()
	local p, ya = s.Position, os.clock()
	local m = (a - p).Magnitude / ES
	V[j] = {
		a = a, m = m, n = e.n, t = ya, asiento = s,
		antes = p, visto = ya, credito = VEL_MAX * COLCHON,
		freno = nil, vel = s.AssemblyLinearVelocity, golpes = 0, golpeT = 0, fuera = nil,
	}
	j:SetAttribute("PasajeG", 0)
	j:SetAttribute("PasajeT", Workspace:GetServerTimeNow())
	j:SetAttribute("Pasaje", a)
	Aviso:FireClient(j, `¡Pasaje a bordo! {math.floor(m)} m. Rápido y sin golpes hay propina.`)
end

local function busca(j: Player)
	local s, cuatro = volante(j)
	local e: Espera? = nil
	if s then
		local cerca = SUBE
		for _, q in E do
			local d = entre(s.Position, q.p)
			if d < cerca then
				e, cerca = q, d
			end
		end
	end
	if not s or not e then
		S[j] = nil
		return
	end
	local ya = os.clock()
	local k = S[j]
	if not k or k.e ~= e then
		S[j] = { e = e, freno = { p = s.Position, t = ya }, dicho = false }
		return
	end
	if not detenido(k.freno, s.Position, ya) or not Datos.de(j) then
		return
	end
	local no: string? = nil
	if not j.Team or j.Team.Name ~= "Civiles" then
		no = "Llevar pasaje es chamba de Civiles."
	elseif not cuatro then
		no = "En moto no cabe el pasaje: trae un auto."
	elseif j:GetAttribute("Destino") ~= nil then
		no = "Primero entrega el paquete."
	elseif j:GetAttribute("Carrera") ~= nil then
		no = "Primero termina la contrarreloj."
	end
	if not no then
		S[j] = nil
		sube(j, s, e)
	elseif not k.dicho then
		k.dicho = true -- una vez por parada
		Aviso:FireClient(j, no)
	end
end

local function llega(j: Player, v: Viaje, seg: number)
	quita(j)
	if v.m / math.max(seg, 0.1) > Config.Encargo.velMax then
		Aviso:FireClient(j, "Ibas más rápido de lo que se puede: no cuenta.")
		return
	end
	local o = persona("Baja", v.a, v.n, true)
	task.delay(6, function()
		o:Destroy()
	end)
	local bono = math.clamp(1.5 - seg / (v.m / BUENA), 0, BONO_MAX)
	local propina = math.max(0, PROPINA - v.golpes * POR_GOLPE)
	local paga = math.floor((Config.Encargo.base + v.m * Config.Encargo.porMetro) * (1 + bono + propina) * Progreso.extra(Rangos.de(j, "Taxista")))
	Datos.suma(j, paga)
	Aviso:FireClient(j, `Pasaje entregado: +${paga}{if v.golpes == 0 then ", con propina completa" elseif propina > 0 then ", con menos propina por los golpes" else ", sin propina por los golpes"}`)
	Rangos.gana(j, "Taxista", 10 + v.m * 0.05)
end

local function revisa(j: Player, v: Viaje)
	local ya = os.clock()
	if volante(j) ~= v.asiento then
		if not v.fuera then
			v.fuera, v.freno = ya, nil
			Aviso:FireClient(j, `Tu pasaje te espera {REGRESA} s: vuelve al auto.`)
		elseif ya - v.fuera > REGRESA then
			quita(j)
			Aviso:FireClient(j, "Tu pasaje se cansó de esperar y se fue.")
		end
		return
	end
	local vel = v.asiento.AssemblyLinearVelocity
	if v.fuera then
		v.fuera, v.vel = nil, vel
	end
	-- la posición llega a saltitos por la red: cada segundo da crédito para avanzar, y se guarda un poco
	local p = v.asiento.Position
	v.credito = math.min(v.credito + VEL_MAX * (ya - v.visto), VEL_MAX * COLCHON) - (p - v.antes).Magnitude
	v.antes, v.visto = p, ya
	if not (v.credito >= 0) then -- escrito así para que un NaN tampoco pase
		quita(j)
		Aviso:FireClient(j, "Ibas más rápido de lo que se puede: no cuenta.")
		return
	end
	-- un golpe es un cambio brusco de velocidad a lo largo del piso; los topes no cuentan
	local dv = vel - v.vel
	v.vel = vel
	if Vector3.new(dv.X, 0, dv.Z).Magnitude > GOLPE * ES and ya - v.golpeT > 1 then
		v.golpes += 1
		v.golpeT = ya
		j:SetAttribute("PasajeG", v.golpes)
	end
	if entre(p, v.a) >= BAJA then
		v.freno = nil
		return
	end
	local f = v.freno
	if not f then
		v.freno = { p = p, t = ya }
	elseif detenido(f, p, ya) then
		llega(j, v, ya - v.t - DETENIDO)
	end
end

function Taxi.sale(j: Player)
	quita(j)
end

function Taxi.inicia()
	carpeta = Instance.new("Folder")
	carpeta.Name = "Pasajeros"
	carpeta.Parent = ReplicatedStorage
	for _, p in Zona.entregas :: { Vector3 } do
		local f = Gente.piso(p)
		if f then
			table.insert(lugares, f)
		end
	end
	for _ = 1, 4 do
		llama()
	end
	Players.PlayerRemoving:Connect(quita)
	task.spawn(function()
		local otro = os.clock() + 15
		while true do
			task.wait(0.1)
			for _, j in Players:GetPlayers() do
				local v = V[j]
				-- un error con una persona no debe parar a las demás
				local ok, e = pcall(function()
					if v then
						revisa(j, v)
					else
						busca(j)
					end
				end)
				if not ok then
					warn("Taxi:", e)
				end
			end
			-- nunca menos de MIN; de ahí a MAX van llegando de a poco
			local ya = os.clock()
			if #E < MIN or (#E < MAX and ya > otro) then
				llama()
				otro = ya + azar:NextNumber(12, 30)
			end
		end
	end)
end

return Taxi

--!strict
-- Tráfico simple: el servidor solo lleva la cuenta de cuánto avanzó cada auto en su recorrido y a qué velocidad va.
-- Se manda como atributos cinco veces por segundo; cada teléfono lo dibuja sin brincos (cliente/Trafico).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.Compartido.Config)
local Ruta = require(ReplicatedStorage.Compartido.Ruta)
local Zona = require(ReplicatedStorage.Compartido.Zona)

local T = Config.Trafico
local ES = Config.E
type Auto = { o: Configuration, r: Ruta.Ruta, s: number, v: number, p: Vector3, d: Vector3, parado: number, pasa: number, fuera: boolean }
local L: { Auto } = {}
local Trafico = {}

-- a cuántos studs hay algo en el camino
local function hueco(a: Auto, estorbos: { Vector3 }, vacios: { Vector3 }): number
	local alcance = T.mira * ES
	for q = 2 * ES, alcance, 1.5 * ES do
		local p = Ruta.en(a.r, a.s + q)
		for _, e in estorbos do
			local d = e - p
			if math.abs(d.Y) < 3 * ES and d.X * d.X + d.Z * d.Z < (1.7 * ES) ^ 2 then
				return q
			end
		end
		if a.pasa <= 0 then
			-- un auto vacío a media calle se espera un rato; luego se pasa de largo, para no hacer fila sin fin
			for _, e in vacios do
				local d = e - p
				if math.abs(d.Y) < 3 * ES and d.X * d.X + d.Z * d.Z < (1.7 * ES) ^ 2 then
					return q
				end
			end
			for _, b in L do
				-- a quien viene de frente no se le espera: va por su carril
				if b ~= a and not b.fuera and a.d:Dot(b.d) > -0.5 then
					local d = b.p - p
					if math.abs(d.Y) < 3 * ES and d.X * d.X + d.Z * d.Z < (2.4 * ES) ^ 2 and (b.p - a.p):Dot(a.d) > 0 then
						return q
					end
				end
			end
		end
	end
	return alcance
end

local function paso(dt: number)
	local estorbos: { Vector3 }, vacios: { Vector3 } = {}, {}
	for _, j in Players:GetPlayers() do
		local r = j.Character and j.Character:FindFirstChild("HumanoidRootPart")
		if r and r:IsA("BasePart") then
			table.insert(estorbos, r.Position)
		end
	end
	local f = Workspace:FindFirstChild("Autos")
	for _, m in if f then f:GetChildren() else {} do
		local ch = m:FindFirstChild("Chasis")
		if ch and ch:IsA("BasePart") then
			local as = m:FindFirstChild("Volante")
			local L2 = if as and as:IsA("VehicleSeat") and as.Occupant then estorbos else vacios
			for _, z in { -1.4, 0, 1.4 } do
				table.insert(L2, ch.CFrame:PointToWorldSpace(Vector3.new(0, 0, z * ES)))
			end
		end
	end
	for _, a in L do
		if a.fuera then
			-- ya salió de la zona: vuelve a entrar por el principio cuando esté libre
			local p0, d0 = Ruta.en(a.r, 0)
			local libre = true
			for _, b in L do
				libre = libre and (b.fuera or (b.p - p0).Magnitude > 9 * ES)
			end
			for _, e in estorbos do
				libre = libre and (e - p0).Magnitude > 9 * ES
			end
			if libre then
				a.fuera, a.s, a.v, a.p, a.d = false, 0, T.vel * 0.6, p0, d0
				a.o:SetAttribute("S", 0)
				a.o:SetAttribute("V", a.v * ES)
				a.o:SetAttribute("Fuera", nil)
			end
			continue
		end
		a.pasa -= dt
		local h = hueco(a, estorbos, vacios) / ES - 4.2 -- deja sitio para su propia trompa
		-- la vuelta que viene pide ir más lento
		local _, d2 = Ruta.en(a.r, a.s + (2 + a.v * 1.1) * ES)
		local curva = math.clamp(a.d:Dot(d2), 0, 1)
		local quiere = math.min(T.vel * (0.3 + 0.7 * curva), math.sqrt(math.max(0, 2 * T.frena * 0.6 * h)))
		a.v += math.clamp(quiere - a.v, -T.frena * dt * 1.6, T.acelera * dt)
		if a.v < 0.3 then
			a.parado += dt
			-- dos autos que se esperan uno al otro en una esquina: uno se anima
			if a.parado > 4 + (a.s % 3) then
				a.pasa, a.parado = 3, 0
			end
		else
			a.parado = 0
		end
		a.s += a.v * ES * dt
		if a.s >= a.r.largo - 1 then
			a.fuera, a.parado = true, 0
			a.o:SetAttribute("Fuera", true)
			continue
		end
		a.p, a.d = Ruta.en(a.r, a.s)
		a.o:SetAttribute("S", a.s)
		a.o:SetAttribute("V", a.v * ES)
	end
end

function Trafico.inicia()
	local f = Instance.new("Folder")
	f.Name = "Trafico"
	local rutas = {}
	for i, p in Zona.rutas do
		rutas[i] = Ruta.nueva(p)
	end
	if #rutas == 0 then
		return
	end
	local TIPOS, COL = { "sedan", "combi", "sedan", "pickup" }, { "f4efe2", "2b86c5", "e2442f", "5fae3e", "f7c531", "8d8a86" }
	for i = 1, T.cuantos do
		local n = (i - 1) % #rutas + 1
		local r = rutas[n]
		local s = r.largo * (math.floor((i - 1) / #rutas) * 0.5 + 0.1)
		local o = Instance.new("Configuration")
		o.Name = "Auto" .. i
		o:SetAttribute("Ruta", n)
		o:SetAttribute("Tipo", TIPOS[(i - 1) % #TIPOS + 1])
		o:SetAttribute("Color", Color3.fromHex(COL[(i - 1) % #COL + 1]))
		o:SetAttribute("S", s)
		o:SetAttribute("V", 0)
		o.Parent = f
		local p, d = Ruta.en(r, s)
		table.insert(L, { o = o, r = r, s = s, v = 0, p = p, d = d, parado = 0, pasa = 0, fuera = false })
	end
	f.Parent = ReplicatedStorage
	task.spawn(function()
		local antes = os.clock()
		while true do
			task.wait(0.2)
			local h = os.clock()
			-- sin nadie en el servidor no hay para quién moverlos
			if #Players:GetPlayers() > 0 then
				paso(math.min(h - antes, 0.5))
			end
			antes = h
		end
	end)
end

return Trafico

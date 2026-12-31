--!strict
-- El día dura Config.DIA segundos y es el mismo para todos: sale de la hora del servidor, sin gastar red.
-- También las luces de noche y el contorno de los cubos.
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage:WaitForChild("Compartido"):WaitForChild("Config"))
local ES = Config.E
local EMPIEZA = 9.5 -- hora a la que abre un servidor nuevo

local noche = false
local lamparas: { BasePart } = {}
local luces: { [BasePart]: SpotLight } = {}
local function faros(m: Instance)
	local ch = m:WaitForChild("Chasis", 10)
	if not ch or not ch:IsA("BasePart") then
		return
	end
	local l = Instance.new("SpotLight")
	l.Name, l.Face, l.Angle, l.Range, l.Brightness = "Faros", Enum.NormalId.Front, 70, 60, 6
	l.Color, l.Shadows, l.Enabled = Color3.fromHex("ffe9b0"), false, false
	l.Parent = ch
end
CollectionService:GetInstanceAddedSignal("Carro"):Connect(faros)
for _, m in CollectionService:GetTagged("Carro") do
	task.spawn(faros, m)
end

-- ventanas y aparadores: de noche se prende casi la mitad. Cada una guarda su color de día
local ventanas: { [BasePart]: Color3 } = {}
local PRENDE = { Ventana = 0.42, Vitrina = 0.6, Entrada = 0.7 } :: { [string]: number }
local function ventana(o: BasePart, si: boolean)
	local dia = ventanas[o]
	if dia then
		o.Material = if si then Enum.Material.Neon else Enum.Material.SmoothPlastic
		o.Color = if si then Color3.fromHex("f2b95c") else dia
	end
end
local vuelta = 0
local function ventanasTodas(si: boolean)
	vuelta += 1
	local yo, n = vuelta, 0
	for o in ventanas do
		if vuelta ~= yo then
			return
		end
		ventana(o, si)
		n += 1
		if n % 60 == 0 then
			task.wait() -- se van prendiendo de a poco, y sin tirones
		end
	end
end

local function prende(si: boolean)
	task.spawn(ventanasTodas, si)
	for _, l in luces do
		l.Enabled = si
	end
end

-- solo dan luz las lámparas cercanas: así también corre en un teléfono
local function cercanas()
	local cam = Workspace.CurrentCamera
	if not cam then
		return
	end
	local p = cam.CFrame.Position
	for _, o in lamparas do
		local cerca = noche and o.Parent ~= nil and (o.Position - p).Magnitude < 70 * ES
		local l = luces[o]
		if cerca and not l then
			local n = Instance.new("SpotLight")
			n.Face, n.Angle, n.Range, n.Brightness, n.Shadows = Enum.NormalId.Bottom, 120, 50, 7, false
			n.Color = Color3.fromHex("ffd98a")
			n.Parent = o
			luces[o] = n
		elseif not cerca and l then
			l:Destroy()
			luces[o] = nil :: any
		end
	end
end

local ciudad = Workspace:WaitForChild("Ciudad")
local function mira(o: Instance)
	if o.Name == "Lámpara" and o:IsA("BasePart") then
		table.insert(lamparas, o)
	elseif PRENDE[o.Name] and o:IsA("BasePart") then
		-- cuáles se prenden sale de su lugar: igual para todos
		local p = o.Position
		if (math.abs(math.sin(p.X * 12.9898 + p.Y * 37.7 + p.Z * 78.233)) * 43758.5453) % 1 < PRENDE[o.Name] then
			ventanas[o] = o.Color
			if noche then
				ventana(o, true)
			end
		end
	elseif (o.Name == "Cubo" or o.Name == "Cima") and o:IsA("BasePart") then
		local s = Instance.new("SelectionBox")
		s.Adornee, s.LineThickness, s.Color3, s.SurfaceTransparency = o, 0.14, Color3.fromHex("1b1620"), 1
		s.Parent = o
	end
end
ciudad.DescendantAdded:Connect(mira)
ciudad.DescendantRemoving:Connect(function(o)
	ventanas[o :: any] = nil
	luces[o :: any] = nil
end)
for _, o in ciudad:GetDescendants() do
	mira(o)
end

local rato = 1
RunService.Heartbeat:Connect(function(dt)
	local t0 = Workspace:GetAttribute("InicioDia")
	if type(t0) ~= "number" then
		return
	end
	local h = (EMPIEZA + (Workspace:GetServerTimeNow() - t0) * 24 / Config.DIA) % 24
	Lighting.ClockTime = h
	rato += dt
	if rato < 0.5 then
		return
	end
	rato = 0
	-- 0 de día, 1 de noche, con su rato de atardecer
	local k = if h < 12 then math.clamp((6.6 - h) / 1.2, 0, 1) else math.clamp((h - 17.8) / 1.2, 0, 1)
	Lighting.Brightness = 2.6 - 0.9 * k
	Lighting.ExposureCompensation = 0.55 * k
	Lighting.Ambient = Color3.new(0.45, 0.43, 0.5):Lerp(Color3.new(0.4, 0.4, 0.58), k)
	Lighting.OutdoorAmbient = Color3.new(0.62, 0.6, 0.66):Lerp(Color3.new(0.44, 0.46, 0.7), k)
	if (k > 0.5) ~= noche then
		noche = k > 0.5
		prende(noche)
	end
	cercanas()
	-- los estacionados van apagados; los del tráfico y los que alguien maneja, prendidos
	for _, m in CollectionService:GetTagged("Carro") do
		local l = m:FindFirstChild("Faros", true)
		if l and l:IsA("SpotLight") then
			local v = m:FindFirstChild("Volante")
			l.Enabled = noche and (m.Name == "AutoTrafico" or (v ~= nil and v:IsA("VehicleSeat") and v.Occupant ~= nil))
		end
	end
end)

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
	l.Name, l.Face, l.Angle, l.Range, l.Brightness = "Faros", Enum.NormalId.Front, 62, 26 * ES, 2.4
	l.Color, l.Shadows, l.Enabled = Color3.fromHex("ffe9b0"), false, noche
	l.Parent = ch
end
CollectionService:GetInstanceAddedSignal("Carro"):Connect(faros)
for _, m in CollectionService:GetTagged("Carro") do
	task.spawn(faros, m)
end

local function prende(si: boolean)
	for _, m in CollectionService:GetTagged("Carro") do
		local l = m:FindFirstChild("Faros", true)
		if l and l:IsA("SpotLight") then
			l.Enabled = si
		end
	end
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
			n.Face, n.Angle, n.Range, n.Brightness, n.Shadows = Enum.NormalId.Bottom, 110, 16 * ES, 2.2, false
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
	elseif (o.Name == "Cubo" or o.Name == "Cima") and o:IsA("BasePart") then
		local s = Instance.new("SelectionBox")
		s.Adornee, s.LineThickness, s.Color3, s.SurfaceTransparency = o, 0.14, Color3.fromHex("1b1620"), 1
		s.Parent = o
	end
end
ciudad.DescendantAdded:Connect(mira)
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
	Lighting.Brightness = 2.6 - 1.4 * k
	Lighting.Ambient = Color3.new(0.45, 0.43, 0.5):Lerp(Color3.new(0.2, 0.2, 0.34), k)
	Lighting.OutdoorAmbient = Color3.new(0.62, 0.6, 0.66):Lerp(Color3.new(0.27, 0.28, 0.46), k)
	if (k > 0.5) ~= noche then
		noche = k > 0.5
		prende(noche)
	end
	cercanas()
end)

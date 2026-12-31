--!strict
-- Contrarreloj: dibuja el siguiente punto y el tiempo. El servidor decide todo (servidor/Carreras); aquí solo se ve.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage:WaitForChild("Compartido"):WaitForChild("Config"))
local yo = Players.LocalPlayer

local TINTA, AMA = Color3.fromHex("1b1620"), Color3.fromHex("f7c531")
local ALTO, ANCHO = 5 * Config.E, 8 * Config.E

-- un solo cilindro que se cambia de lugar
local marca = Instance.new("Part")
marca.Name = "PuntoCarrera"
marca.Shape = Enum.PartType.Cylinder
marca.Size = Vector3.new(ALTO, ANCHO, ANCHO) -- el eje del cilindro es X: se acuesta para que quede parado
marca.Anchored, marca.CanCollide, marca.CanQuery, marca.CanTouch, marca.CastShadow = true, false, false, false, false
marca.Material, marca.Color, marca.Transparency = Enum.Material.Neon, AMA, 0.65

local cartel = Instance.new("BillboardGui")
cartel.Size = UDim2.fromOffset(170, 40)
cartel.AlwaysOnTop, cartel.MaxDistance = true, 5000
cartel.StudsOffsetWorldSpace = Vector3.new(0, ALTO / 2 + 4, 0)
cartel.Parent = marca
local letrero = Instance.new("TextLabel")
letrero.Size = UDim2.fromScale(1, 1)
letrero.Font, letrero.TextSize, letrero.TextColor3 = Enum.Font.Bangers, 24, TINTA
letrero.BackgroundColor3, letrero.BorderSizePixel, letrero.Text = AMA, 0, ""
letrero.Parent = cartel
local borde = Instance.new("UIStroke")
borde.Thickness, borde.Color, borde.ApplyStrokeMode = 3, TINTA, Enum.ApplyStrokeMode.Border
borde.Parent = letrero

local function mueve()
	local p = yo:GetAttribute("Carrera")
	if typeof(p) == "Vector3" then
		marca.CFrame = CFrame.new(p + Vector3.new(0, ALTO / 2, 0)) * CFrame.Angles(0, 0, math.pi / 2)
		marca.Parent = Workspace
	else
		marca.Parent = nil
	end
end
yo:GetAttributeChangedSignal("Carrera"):Connect(mueve)
mueve()

RunService.Heartbeat:Connect(function()
	if not marca.Parent then
		return
	end
	local t, n = yo:GetAttribute("CarreraT"), yo:GetAttribute("CarreraN")
	local seg = if type(t) == "number" then math.max(0, Workspace:GetServerTimeNow() - t) else 0
	letrero.Text = string.format("%.1f s · %s", seg, if type(n) == "string" then n else "")
end)

--!strict
-- Estrellas de buscado, justo debajo de la ficha de nivel, y el paso de las patrullas a pie. Todo lo decide servidor/Buscado; aquí solo se dibuja.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local yo = Players.LocalPlayer

local MAX = 5
-- la ficha y su borde acaban en 49; el aviso y el suyo empiezan en 67
local Y, ALTO = 50, 16
local TINTA, AMA, ROJO, GRIS = Color3.fromHex("1b1620"), Color3.fromHex("f7c531"), Color3.fromHex("e2442f"), Color3.fromHex("6d6675")

local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.DisplayOrder = "Buscado", false, -1 -- detrás del panel de Interfaz
gui.Parent = yo:WaitForChild("PlayerGui")
local tira = Instance.new("Frame")
tira.AnchorPoint, tira.Position = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, Y)
tira.Size = UDim2.fromOffset(MAX * (ALTO + 6) + 12, ALTO)
tira.BackgroundColor3, tira.BorderSizePixel, tira.Visible = TINTA, 0, false
tira.Parent = gui
local esquina = Instance.new("UICorner")
esquina.CornerRadius = UDim.new(0.5, 0)
esquina.Parent = tira
local L: { TextLabel } = {}
for i = 1, MAX do
	local t = Instance.new("TextLabel")
	t.Position, t.Size = UDim2.fromOffset(6 + (i - 1) * (ALTO + 6), 0), UDim2.fromOffset(ALTO + 6, ALTO)
	t.BackgroundTransparency, t.Text, t.Font, t.TextSize, t.TextColor3 = 1, "★", Enum.Font.GothamBold, ALTO, GRIS
	t.Parent = tira
	L[i] = t
end

local antes = 0
local function pinta()
	local v = yo:GetAttribute("Estrellas")
	local n = if type(v) == "number" then math.clamp(v, 0, MAX) else 0
	tira.Visible = n > 0
	for i, t in L do
		local color = if i <= n then AMA else GRIS
		if i <= n and i > antes then
			t.TextColor3 = ROJO -- la nueva llega en rojo
			TweenService:Create(t, TweenInfo.new(0.7), { TextColor3 = color }):Play()
		elseif i > n or antes ~= n then
			TweenService:Create(t, TweenInfo.new(0.1), { TextColor3 = color }):Play()
		end
	end
	antes = n
end
yo:GetAttributeChangedSignal("Estrellas"):Connect(pinta)
pinta()

-- ---------- paso de las patrullas ----------
local MIEMBROS = { ["Left Shoulder"] = 1, ["Right Shoulder"] = -1, ["Left Hip"] = -1, ["Right Hip"] = 1 } :: { [string]: number }
local fase: { [Instance]: number } = {}
local base: { [Motor6D]: CFrame } = {}
CollectionService:GetInstanceRemovedSignal("Patrulla"):Connect(function(m)
	fase[m] = nil
	for w in base do
		if not w:IsDescendantOf(game) or w:IsDescendantOf(m) then
			base[w] = nil
		end
	end
end)
RunService.Heartbeat:Connect(function(dt)
	for _, m in CollectionService:GetTagged("Patrulla") do
		local r, to = m:FindFirstChild("HumanoidRootPart"), m:FindFirstChild("Torso")
		if not r or not r:IsA("BasePart") or not to then
			continue
		end
		local v = r.AssemblyLinearVelocity
		local vel = Vector3.new(v.X, 0, v.Z).Magnitude
		local f = (fase[m] or 0) + vel * dt * 0.55
		fase[m] = f
		local abre = math.sin(f) * math.clamp(vel / 18, 0, 1) * 0.9
		for n, s in MIEMBROS do
			local w = to:FindFirstChild(n)
			if w and w:IsA("Motor6D") then
				local c = base[w] or w.C0
				base[w] = c
				w.C0 = c * CFrame.Angles(abre * s, 0, 0)
			end
		end
	end
end)

--!strict
-- Dibuja los llamados de la calle (servidor/Llamados): el auto que echa humo, la persona mareada, el auto mal estacionado
-- y el auto pedido. Los letreros y los avisos de cercanía solo salen para quien puede atenderlos.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage:WaitForChild("Compartido"):WaitForChild("Config"))
local yo = Players.LocalPlayer
local ES = Config.E
local TINTA = Color3.fromHex("1b1620")
local COLOR = { mecanico = "f7a031", paramedico = "ff8fa3", transito = "8fc7ff", pista = "c9a8ff", golpe = "f7c531", pedido = "e2442f" } :: { [string]: string }
local ICONO = { mecanico = "🔧", paramedico = "⛑️", transito = "📋", pista = "🔎", golpe = "💰", pedido = "🔑" } :: { [string]: string }

local function letrero(p: Instance, id: string, texto: string, sube: number): BillboardGui
	local b = Instance.new("BillboardGui")
	b.Name = "Marca"
	b.Size, b.AlwaysOnTop, b.MaxDistance = UDim2.fromOffset(186, 34), true, 130 * ES
	b.StudsOffsetWorldSpace = Vector3.new(0, sube, 0)
	local l = Instance.new("TextLabel")
	l.Size, l.Font, l.TextSize, l.TextColor3 = UDim2.fromScale(1, 1), Enum.Font.Bangers, 20, TINTA
	l.BackgroundColor3, l.BorderSizePixel, l.Text = Color3.fromHex(COLOR[id]), 0, `{ICONO[id]} {texto}`
	local u = Instance.new("UIStroke")
	u.Thickness, u.Color, u.ApplyStrokeMode = 3, TINTA, Enum.ApplyStrokeMode.Border
	u.Parent = l
	l.Parent = b
	b.Parent = p
	return b
end

local function auto(p: BasePart, az: Random): Model
	local tipo = ({ "sedan", "pickup", "combi" })[az:NextInteger(1, 3)]
	local F = (Config.Autos :: any)[tipo]
	local m = Instance.new("Model")
	m.Name = "AutoLlamado"
	m:SetAttribute("Tipo", tipo)
	m:SetAttribute("Color", Color3.fromHex(({ "c9ced2", "8c2f39", "3c5a8a", "5fae3e" })[az:NextInteger(1, 4)]))
	local ch = Instance.new("Part")
	ch.Name, ch.Transparency, ch.Anchored, ch.CanTouch = "Chasis", 1, true, false
	ch.Size = Vector3.new(F.ancho * 0.94, F.alto * 0.8, F.largo * 0.96) * ES
	ch.CFrame = p.CFrame * CFrame.new(0, F.centro * ES - 2, 0)
	ch.Parent = m
	m.PrimaryPart = ch
	m.Parent = p
	CollectionService:AddTag(m, "Carro")
	return m
end

local function persona(p: BasePart, az: Random): Model
	local m = Instance.new("Model")
	local PIEL, ROPA = { "f1c9a5", "d9a066", "b97a4b", "8d5a3a" }, { "e2442f", "2b86c5", "5fae3e", "7d4bb0", "e8792b" }
	local piel, ropa = Color3.fromHex(PIEL[az:NextInteger(1, #PIEL)]), Color3.fromHex(ROPA[az:NextInteger(1, #ROPA)])
	-- sentada en la banqueta con la cabeza en las manos
	local function q(x: number, y: number, z: number, c: Color3, cf: CFrame): Part
		local o = Instance.new("Part")
		o.Size, o.Color, o.Material, o.CFrame = Vector3.new(x, y, z), c, Enum.Material.SmoothPlastic, p.CFrame * CFrame.new(0, -2, 0) * cf
		o.Anchored, o.CanCollide, o.CanQuery, o.CanTouch = true, false, false, false
		o.Parent = m
		return o
	end
	local pan = Color3.fromHex("2a3550")
	q(0.8, 0.9, 2.2, pan, CFrame.new(-0.5, 0.5, -1.1) * CFrame.Angles(0.25, 0, 0))
	q(0.8, 0.9, 2.2, pan, CFrame.new(0.5, 0.5, -1.1) * CFrame.Angles(0.25, 0, 0))
	q(1.8, 2, 1, ropa, CFrame.new(0, 1.45, -0.2) * CFrame.Angles(-0.35, 0, 0))
	q(0.6, 1.8, 0.7, ropa, CFrame.new(-0.95, 2, -0.95) * CFrame.Angles(1.9, 0, -0.35))
	q(0.6, 1.8, 0.7, ropa, CFrame.new(0.95, 2, -0.95) * CFrame.Angles(1.9, 0, 0.35))
	local ca = q(1.15, 1.15, 1.15, piel, CFrame.new(0, 2.85, -0.85) * CFrame.Angles(-0.5, 0, 0))
	q(1.25, 0.4, 1.25, Color3.fromHex("3a2618"), CFrame.new(0, 3.35, -0.6) * CFrame.Angles(-0.5, 0, 0))
	local d = Instance.new("Decal")
	d.Texture, d.Face, d.Parent = "rbxasset://textures/face.png", Enum.NormalId.Front, ca
	m.Parent = p
	return m
end

local function viste(o: Instance)
	if not o:IsA("BasePart") then
		return
	end
	local id = o:GetAttribute("Tipo")
	if type(id) ~= "string" then
		return
	end
	local n = o:GetAttribute("N")
	local az = Random.new(if type(n) == "number" then n else 1)
	local marca = letrero(o, id, (o:GetAttribute("Texto") :: string?) or "", 6)
	local humo: Smoke? = nil
	if id == "paramedico" then
		persona(o, az)
	elseif id == "pista" then
		-- una bolsa de evidencia con su número
		for i, q in { { 1.5, 0.3, 1.1, "f6ecd2", -1.8 }, { 0.9, 1.1, 0.12, "f7c531", -1.3 }, { 0.5, 0.5, 0.5, "e2442f", -1.5 } } :: { { any } } do
			local p = Instance.new("Part")
			p.Size, p.Color, p.Material = Vector3.new(q[1], q[2], q[3]), Color3.fromHex(q[4]), Enum.Material.SmoothPlastic
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
			p.CFrame = o.CFrame * CFrame.new(if i == 2 then 1.3 else 0, q[5], if i == 3 then 0.2 else 0)
			p.Parent = o
		end
	else
		local m = auto(o, az)
		if id == "mecanico" then
			local ch = m.PrimaryPart :: BasePart
			local a = Instance.new("Attachment")
			a.Position = Vector3.new(0, ch.Size.Y * 0.3, -ch.Size.Z * 0.36)
			a.Parent = ch
			local h = Instance.new("Smoke")
			h.Color, h.Opacity, h.RiseVelocity, h.Size = Color3.fromHex("4a464e"), 0.35, 5, 1.2
			h.Parent = a
			humo = h
		end
	end
	o:GetAttributeChangedSignal("Hecho"):Connect(function()
		marca.Enabled = false
		if humo then
			humo.Enabled = false
		end
	end)
end

local casa = Workspace:WaitForChild("Llamados")
casa.ChildAdded:Connect(viste)
for _, o in casa:GetChildren() do
	task.spawn(viste, o)
end

-- los de otro bando ni se anuncian
local pedidos: { [Instance]: { Instance } } = {}
task.spawn(function()
	while true do
		local mio = if yo.Team then yo.Team.Name else ""
		for _, o in casa:GetChildren() do
			local si = o:GetAttribute("Bando") == mio and not o:GetAttribute("Hecho")
			local b, pr = o:FindFirstChild("Marca"), o:FindFirstChildOfClass("ProximityPrompt")
			if b and b:IsA("BillboardGui") then
				b.Enabled = si
			end
			if pr then
				pr.Enabled = si
			end
		end
		-- el golpe del día: lo ve Barrio, desde cualquier lado
		local g = Workspace:FindFirstChild("GolpeDelDia")
		if g then
			local si = mio == "Barrio" and g:GetAttribute("Listo") == true
			local b = g:FindFirstChild("Marca")
			if not b then
				local n = letrero(g, "golpe", `Golpe del día: {g:GetAttribute("Nombre")}`, 6)
				n.Size, n.MaxDistance, b = UDim2.fromOffset(290, 36), 5000, n
			end
			(b :: BillboardGui).Enabled = si
		end
		local autos = Workspace:FindFirstChild("Autos")
		for _, m in if autos then autos:GetChildren() else {} do
			local si = mio == "Barrio" and m:GetAttribute("Pedido") == true
			local ya = pedidos[m]
			if si and not ya then
				local ch = m:FindFirstChild("Chasis")
				if ch then
					local h = Instance.new("Highlight")
					h.FillTransparency, h.OutlineColor = 1, Color3.fromHex("e2442f")
					h.Parent = m
					pedidos[m] = { h, letrero(ch, "pedido", "Auto pedido", 7) }
				end
			elseif not si and ya then
				for _, q in ya do
					q:Destroy()
				end
				pedidos[m] = nil :: any
			end
		end
		-- la ventana de galeras solo le sirve a quien está adentro
		local v = Workspace:FindFirstChild("VentanaGaleras", true)
		local pr = v and v:FindFirstChildOfClass("ProximityPrompt")
		if pr then
			pr.Enabled = yo:GetAttribute("Preso") ~= nil
		end
		task.wait(0.6)
	end
end)

--!strict
-- Dibuja lo de todos: gorros hechos en Blender, cable y punta del gancho. Las mallas se arman aquí, en cada teléfono,
-- con los datos del lugar: no se sube ningún modelo a la cuenta. En un juego publicado hay que activar "Allow Mesh / Image APIs".
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Catalogo = require(Compartido:WaitForChild("Catalogo"))
local Mallas = require(Compartido:WaitForChild("Mallas"))

local modelo, pega = Mallas.modelo, Mallas.pega

local function vesteGorro(j: Player)
	local c = j.Character
	local cabeza = c and c:FindFirstChild("Head")
	if not c or not cabeza or not cabeza:IsA("BasePart") then
		return
	end
	local id = j:GetAttribute("Gorro")
	local viejo = c:FindFirstChild("GorroIzcalli")
	if viejo then
		viejo:Destroy()
	end
	-- lo que traía el avatar en la cabeza se esconde mientras usa un gorro del juego, y regresa al quitárselo
	local function propios(ver: boolean)
		for _, a in c:GetChildren() do
			if a:IsA("Accessory") and (a.AccessoryType == Enum.AccessoryType.Hat or a.AccessoryType == Enum.AccessoryType.Hair) then
				local m = a:FindFirstChild("Handle")
				if m and m:IsA("BasePart") then
					if m:GetAttribute("Antes") == nil then
						m:SetAttribute("Antes", m.Transparency)
					end
					m.Transparency = if ver then m:GetAttribute("Antes") :: number else 1
				end
			end
		end
	end
	propios(true)
	local cosa = type(id) == "string" and Catalogo.Cosas[id]
	if not cosa or not cosa.modelo then
		return
	end
	local h = modelo(cosa.modelo)
	if not h or j.Character ~= c or j:GetAttribute("Gorro") ~= id then
		return
	end
	local caja = Instance.new("Model")
	caja.Name = "GorroIzcalli"
	pega(h, cabeza, cabeza.Size.Y / 0.255, CFrame.new(0, -0.01 * cabeza.Size.Y, 0), cosa.tinte, caja)
	caja.Parent = c
	propios(false)
end

-- ---------- autos ----------
local CollectionService = game:GetService("CollectionService")
local function visteAuto(o: Instance)
	local m = o :: Model
	local ch = m:WaitForChild("Chasis", 10)
	if not ch or not ch:IsA("BasePart") or m:FindFirstChild("Vista") then
		return
	end
	local tipo = m:GetAttribute("Tipo") :: string
	local F = (Config.Autos :: any)[tipo]
	local cuerpo, rueda = modelo("auto_" .. tipo), modelo("rueda_" .. tipo)
	if not cuerpo or not rueda or not m.Parent then
		return
	end
	local vis = Instance.new("Model")
	vis.Name = "Vista"
	-- lo que se tiñe va en su propio grupo, para repintarlo sin rehacer el auto
	local pintado = Instance.new("Model")
	pintado.Name = "Pintado"
	local lugar = CFrame.new(0, -F.centro * Config.E, 0)
	pega({ fijo = cuerpo.fijo, tinte = nil }, ch, Config.E, lugar, nil, vis)
	pega({ fijo = nil, tinte = cuerpo.tinte }, ch, Config.E, lugar, m:GetAttribute("Color") :: Color3?, pintado)
	pintado.Parent = vis
	for _, r in F.ruedas do
		local d = Instance.new("Model")
		local base = CFrame.new((Vector3.new(r[1], r[2], r[3]) - Vector3.new(0, F.centro, 0)) * Config.E)
		pega(rueda, ch, Config.E, base, nil, d)
		for _, w in d:GetDescendants() do
			if w:IsA("Weld") then
				w:SetAttribute("Rueda", base)
				w:SetAttribute("Frente", r[3] < 0)
			end
		end
		d.Parent = vis
	end
	vis.Parent = m
	m:GetAttributeChangedSignal("Color"):Connect(function()
		local color = m:GetAttribute("Color")
		if typeof(color) ~= "Color3" then
			return
		end
		for _, p in pintado:GetChildren() do
			if p:IsA("MeshPart") then
				p.Color = color
			end
		end
	end)
end
CollectionService:GetInstanceAddedSignal("Carro"):Connect(visteAuto)
for _, o in CollectionService:GetTagged("Carro") do
	task.spawn(visteAuto, o)
end

-- ---------- cables ----------
type Cable = { rayo: Beam, a: Attachment, b: Attachment, base: BasePart, punta: Model?, id: string }
type Mano = { mia: string, suya: string, parte: string }
local MANOS: { Mano } = {
	{ mia = "AnclaMia", suya = "Ancla", parte = "LeftHand" },
	{ mia = "AnclaMia2", suya = "Ancla2", parte = "RightHand" },
}
-- uno por mano: [persona][1 izquierda, 2 derecha]
local cables: { [Player]: { [number]: Cable } } = {}
local salida: { [Player]: { [number]: { ancla: Vector3, t: number } } } = {}
local function cable(j: Player, i: number): Cable
	local suyos = cables[j] or {}
	cables[j] = suyos
	local ya = suyos[i]
	if ya then
		return ya
	end
	local base = Instance.new("Part")
	base.Anchored, base.CanCollide, base.CanQuery, base.CanTouch = true, false, false, false
	base.Transparency, base.Size = 1, Vector3.one * 0.2
	base.Parent = Workspace
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.Parent, b.Parent = Workspace.Terrain, base
	local r = Instance.new("Beam")
	r.Attachment0, r.Attachment1 = a, b
	r.Width0, r.Width1, r.Segments, r.FaceCamera = 0.3, 0.3, 12, true
	r.LightInfluence, r.LightEmission = 0.4, 0.1
	r.Parent = base
	local k: Cable = { rayo = r, a = a, b = b, base = base, punta = nil, id = "?" }
	suyos[i] = k
	return k
end

local function quitaCables(j: Player)
	local suyos = cables[j]
	cables[j], salida[j] = nil, nil
	if suyos then
		for _, k in suyos do
			k.base:Destroy()
			k.a:Destroy()
		end
	end
end

-- color del cable y forma de la punta, según el gancho puesto
local function visteCable(j: Player, i: number, k: Cable)
	local id = (j:GetAttribute("Gancho") :: string?) or ""
	if k.id == id then
		return
	end
	k.id = id
	local cosa = Catalogo.Cosas[id]
	k.rayo.Color = ColorSequence.new(if cosa and cosa.color then cosa.color else Color3.fromHex("2a2630"))
	if k.punta then
		k.punta:Destroy()
		k.punta = nil
	end
	task.spawn(function()
		local h = modelo(if cosa and cosa.modelo then cosa.modelo else "garra")
		local suyos = cables[j]
		if h and suyos and suyos[i] == k and k.id == id then
			local m = Instance.new("Model")
			pega(h, k.base, 1.5 * Config.E, CFrame.identity, nil, m)
			m.Parent = k.base
			k.punta = m
		end
	end)
end

local function dibuja(j: Player, i: number, m: Mano)
	local c = j.Character
	local ancla = c and (c:GetAttribute(if j == Players.LocalPlayer then m.mia else m.suya) :: Vector3?)
	local mano = c and (c:FindFirstChild(m.parte) or c:FindFirstChild("HumanoidRootPart"))
	local tiros = salida[j] or {}
	salida[j] = tiros
	if not ancla or not mano or not mano:IsA("BasePart") then
		tiros[i] = nil
		local suyos = cables[j]
		local k = suyos and suyos[i]
		if k and k.rayo.Enabled then
			k.rayo.Enabled = false
			k.base.CFrame = CFrame.new(0, -500, 0)
		end
		return
	end
	local s = tiros[i]
	if not s or s.ancla ~= ancla then
		s = { ancla = ancla, t = os.clock() }
		tiros[i] = s
	end
	local k = cable(j, i)
	visteCable(j, i, k)
	local de = mano.Position
	local d = ancla - de
	local f = math.min(1, (os.clock() - s.t) * Config.Gancho.vuela / math.max(1, d.Magnitude))
	local fin = de + d * f
	k.a.WorldPosition = de
	k.base.CFrame = CFrame.lookAt(fin, fin + d) -- el modelo apunta a -z, igual que lookAt
	local flojo = (1 - f) * 3
	k.rayo.CurveSize0, k.rayo.CurveSize1 = math.sin(os.clock() * 30) * flojo, math.cos(os.clock() * 24) * flojo
	k.rayo.Enabled = true
end
RunService.Heartbeat:Connect(function()
	for _, j in Players:GetPlayers() do
		for i, m in MANOS do
			dibuja(j, i, m)
		end
	end
end)

local function sigue(j: Player)
	j:GetAttributeChangedSignal("Gorro"):Connect(function()
		vesteGorro(j)
	end)
	j.CharacterAppearanceLoaded:Connect(function()
		vesteGorro(j)
	end)
	j.CharacterAdded:Connect(function(c)
		c:WaitForChild("Head", 10)
		vesteGorro(j)
	end)
	vesteGorro(j)
end
Players.PlayerAdded:Connect(sigue)
for _, j in Players:GetPlayers() do
	task.spawn(sigue, j)
end
Players.PlayerRemoving:Connect(quitaCables)

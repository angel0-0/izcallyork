--!strict
-- Dibuja lo de todos: gorros hechos en Blender, cable y punta del gancho. Las mallas se arman aquí, en cada teléfono,
-- con los datos del lugar: no se sube ningún modelo a la cuenta. En un juego publicado hay que activar "Allow Mesh / Image APIs".
local AssetService = game:GetService("AssetService")
local EncodingService = game:GetService("EncodingService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Catalogo = require(Compartido:WaitForChild("Catalogo"))
local Modelos = Compartido:WaitForChild("Modelos")

type Hecha = { fijo: MeshPart?, tinte: MeshPart? }
local hechas: { [string]: Hecha } = {}

-- grupo: { color, vértices (int16, 1/escala m), triángulos (uint16) } en base64
local function malla(grupos: { any }, escala: number): MeshPart?
	if #grupos == 0 then
		return nil
	end
	local em = AssetService:CreateEditableMesh()
	if not em then
		return nil
	end
	-- primero la caja que la envuelve: los vértices se guardan ya centrados, porque la malla conserva su origen al cambiar de tamaño
	local lo, hi, V = Vector3.one * 1e9, Vector3.one * -1e9, {}
	for i, g in grupos do
		local pv = EncodingService:Base64Decode(buffer.fromstring(g[2]))
		V[i] = table.create(buffer.len(pv) // 6)
		for v = 0, buffer.len(pv) // 6 - 1 do
			local q = Vector3.new(buffer.readi16(pv, v * 6), buffer.readi16(pv, v * 6 + 2), buffer.readi16(pv, v * 6 + 4)) / escala
			lo, hi = lo:Min(q), hi:Max(q)
			V[i][v + 1] = q
		end
	end
	local medio = (lo + hi) / 2
	for i, g in grupos do
		local pi = EncodingService:Base64Decode(buffer.fromstring(g[3]))
		local col = em:AddColor(Color3.fromHex(g[1]), 1)
		local ids = {}
		for v, q in V[i] do
			ids[v - 1] = em:AddVertex(q - medio)
		end
		for f = 0, buffer.len(pi) // 6 - 1 do
			local a, b, c = ids[buffer.readu16(pi, f * 6)], ids[buffer.readu16(pi, f * 6 + 2)], ids[buffer.readu16(pi, f * 6 + 4)]
			local cara = em:AddTriangle(a, b, c)
			em:SetFaceColors(cara, { col, col, col })
		end
		if i % 4 == 0 then
			task.wait()
		end
	end
	-- ya no cambia: se vuelve contenido fijo para gastar menos memoria
	local r, contenido = AssetService:CreateDataModelContentAsync(Content.fromObject(em))
	local p
	if r == Enum.CreateContentResult.Success then
		p = AssetService:CreateMeshPartAsync(contenido, { CollisionFidelity = Enum.CollisionFidelity.Box })
		em:Destroy()
	else
		p = AssetService:CreateMeshPartAsync(Content.fromObject(em), { CollisionFidelity = Enum.CollisionFidelity.Box })
	end
	p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = false, false, false, true
	p.Material = Enum.Material.SmoothPlastic
	p.DoubleSided = true
	p:SetAttribute("Centro", medio) -- la parte queda centrada en su caja: aquí se guarda dónde iba
	return p
end

local cola = false
local function modelo(nombre: string): Hecha?
	while cola do
		task.wait()
	end
	local ya = hechas[nombre]
	if ya then
		return ya
	end
	local m = Modelos:FindFirstChild(nombre)
	if not m or not m:IsA("ModuleScript") then
		return nil
	end
	cola = true
	local ok, r = pcall(function(): Hecha
		local d = (require)(m) :: any
		return { fijo = malla(d.fijo, d.escala), tinte = malla(d.tinte, d.escala) }
	end)
	cola = false
	if ok then
		hechas[nombre] = r
		return r
	end
	warn("No se pudo armar", nombre, r)
	return nil
end

-- pone una copia pegada a una parte; esc convierte metros del modelo a studs. El centro de la malla se conserva
local function pega(h: Hecha, a: BasePart, esc: number, desde: CFrame, tinte: Color3?, dentro: Instance)
	for k, base in { fijo = h.fijo, tinte = h.tinte } :: { [string]: MeshPart? } do
		if not base then
			continue
		end
		local p = base:Clone()
		local centro = (base:GetAttribute("Centro") :: Vector3?) or Vector3.zero
		p.Size = base.Size * esc
		p.Color = if k == "tinte" and tinte then tinte else Color3.new(1, 1, 1)
		local w = Instance.new("Weld")
		w.Part0, w.Part1 = a, p
		w.C0 = desde * CFrame.new(centro * esc)
		w.Parent = p
		p.Parent = dentro
	end
end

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
	pega(cuerpo, ch, Config.E, CFrame.new(0, -F.centro * Config.E, 0), m:GetAttribute("Color") :: Color3?, vis)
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
end
CollectionService:GetInstanceAddedSignal("Carro"):Connect(visteAuto)
for _, o in CollectionService:GetTagged("Carro") do
	task.spawn(visteAuto, o)
end

-- ---------- cables ----------
type Cable = { rayo: Beam, a: Attachment, b: Attachment, base: BasePart, punta: Model?, id: string }
local cables: { [Player]: Cable } = {}
local function cable(j: Player): Cable
	local ya = cables[j]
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
	cables[j] = k
	return k
end

local function quitaCable(j: Player)
	local k = cables[j]
	if k then
		cables[j] = nil
		k.base:Destroy()
		k.a:Destroy()
	end
end

local salida: { [Player]: { ancla: Vector3, t: number } } = {}
RunService.PreRender:Connect(function()
	for _, j in Players:GetPlayers() do
		local c = j.Character
		local ancla = c and (c:GetAttribute(if j == Players.LocalPlayer then "AnclaMia" else "Ancla") :: Vector3?)
		local mano = c and (c:FindFirstChild("LeftHand") or c:FindFirstChild("HumanoidRootPart"))
		if not ancla or not mano or not mano:IsA("BasePart") then
			salida[j] = nil
			local k = cables[j]
			if k and k.rayo.Enabled then
				k.rayo.Enabled = false
				k.base.CFrame = CFrame.new(0, -500, 0)
			end
			continue
		end
		local s = salida[j]
		if not s or s.ancla ~= ancla then
			s = { ancla = ancla, t = os.clock() }
			salida[j] = s
		end
		local k = cable(j)
		local id = (j:GetAttribute("Gancho") :: string?) or ""
		if k.id ~= id then
			k.id = id
			local cosa = Catalogo.Cosas[id]
			k.rayo.Color = ColorSequence.new(if cosa and cosa.color then cosa.color else Color3.fromHex("2a2630"))
			if k.punta then
				k.punta:Destroy()
				k.punta = nil
			end
			task.spawn(function()
				local h = modelo(if cosa and cosa.modelo then cosa.modelo else "garra")
				if h and cables[j] == k and k.id == id then
					local m = Instance.new("Model")
					pega(h, k.base, 1.5 * Config.E, CFrame.identity, nil, m)
					m.Parent = k.base
					k.punta = m
				end
			end)
		end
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
Players.PlayerRemoving:Connect(function(j)
	quitaCable(j)
	salida[j] = nil
end)

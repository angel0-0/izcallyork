--!strict
-- Las armas de juguete del lado de quien mira: lo que se trae en la mano o al hombro, lo que vuela, el confeti, los golpes,
-- el Aguante y caer noqueado. A quién le pega y cuánto lo decide el servidor.
local ContextActionService = game:GetService("ContextActionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Mallas = require(Compartido:WaitForChild("Mallas"))
local Remotos = ReplicatedStorage:WaitForChild("Remotos")
local Remoto = Remotos:WaitForChild("Arma") :: RemoteEvent
local Pide = Remotos:WaitForChild("Pide") :: RemoteFunction
local yo = Players.LocalPlayer
local A, ES = Config.Lanza, Config.E

type Perro = { m: Model, patas: { Mallas.Pata }, p: Vector3, v: Vector3, t: number, corre: boolean, g: number, s: number }
local P: { [number]: Perro } = {}
local cayo: { [number]: Vector3 } = {} -- los que llegaron antes de terminar de armarse
local COL = { "e2442f", "f7c531", "2b86c5", "5fae3e", "e38fb0", "7d4bb0", "ff8a2a" }

local function perro(mascota: string): (Model?, { Mallas.Pata })
	local m = Instance.new("Model")
	local base = Instance.new("Part")
	base.Size, base.Transparency = Vector3.one * 0.2, 1
	base.Anchored, base.CanCollide, base.CanQuery, base.CanTouch = true, false, false, false
	base.Parent = m
	m.PrimaryPart = base
	local patas = if mascota ~= "" then Mallas.animal(mascota, base, ES * 1.5, function()
		return true
	end) else nil
	if not patas then
		local h = Mallas.modelo("perro")
		if not h then
			return nil, {}
		end
		Mallas.pega(h, base, ES * 1.5, CFrame.identity, nil, m)
	end
	m.Parent = Workspace
	return m, patas or {}
end

local function confeti(p: Vector3)
	for i = 1, 22 do
		local q = Instance.new("Part")
		q.Size = Vector3.new(0.5, 0.06, 0.35)
		q.Color, q.Material = Color3.fromHex(COL[i % #COL + 1]), Enum.Material.SmoothPlastic
		q.CanCollide, q.CanQuery, q.CanTouch, q.CastShadow = false, false, false, false
		q.CFrame = CFrame.new(p + Vector3.new(0, 0.6, 0)) * CFrame.Angles(math.random() * 6, math.random() * 6, 0)
		q.AssemblyLinearVelocity = Vector3.new(math.random() - 0.5, 0.35 + math.random() * 0.6, math.random() - 0.5) * 60
		q.AssemblyAngularVelocity = Vector3.new(math.random(), math.random(), math.random()) * 20
		q.Parent = Workspace
		Debris:AddItem(q, 1.6)
	end
	local b = Instance.new("Part")
	b.Shape, b.Anchored, b.CanCollide, b.CanQuery, b.CanTouch, b.CastShadow = Enum.PartType.Ball, true, false, false, false, false
	b.Material, b.Color, b.Transparency, b.CFrame, b.Size = Enum.Material.Neon, Color3.fromHex("ffd84a"), 0.35, CFrame.new(p), Vector3.one * 2
	b.Parent = Workspace
	game:GetService("TweenService"):Create(b, TweenInfo.new(0.3), { Size = Vector3.one * A.radio * ES * 1.6, Transparency = 1 }):Play()
	Debris:AddItem(b, 0.4)
end

-- ---------- efectos de las demás armas ----------
local function color(): Color3
	return Color3.fromHex(COL[math.random(#COL)])
end
local function adorno(tam: Vector3, col: Color3, seg: number): Part
	local q = Instance.new("Part")
	q.Size, q.Color, q.Material = tam, col, Enum.Material.SmoothPlastic
	q.Anchored, q.CanCollide, q.CanQuery, q.CanTouch, q.CastShadow = true, false, false, false, false
	Debris:AddItem(q, seg)
	return q
end
local function partes(j: Player): (Humanoid?, BasePart?)
	local c = j.Character
	local h = c and c:FindFirstChildOfClass("Humanoid")
	local r = c and c:FindFirstChild("HumanoidRootPart")
	return if h and h.Health > 0 then h else nil, if r and r:IsA("BasePart") then r else nil
end
local function mano(j: Player): BasePart?
	local c = j.Character
	local m = c and (c:FindFirstChild("RightHand") or c:FindFirstChild("Right Arm"))
	return if m and m:IsA("BasePart") then m else nil
end

local DICE = { "¡PUM!", "¡ZAS!", "¡PAM!", "¡TOMA!", "¡SOPAS!", "¡CUAS!" }
local function letrero(p: Vector3, fuerte: boolean)
	local q = adorno(Vector3.one * 0.2, Color3.new(1, 1, 1), 0.5)
	q.Transparency, q.Position = 1, p + Vector3.new((math.random() - 0.5) * 2, 4, (math.random() - 0.5) * 2)
	local b = Instance.new("BillboardGui")
	b.Size, b.AlwaysOnTop, b.MaxDistance = UDim2.fromScale(if fuerte then 9 else 6, if fuerte then 3.6 else 2.4), true, 250
	local t = Instance.new("TextLabel")
	t.Size, t.BackgroundTransparency, t.TextScaled = UDim2.fromScale(1, 1), 1, true
	t.Font, t.Text, t.Rotation = Enum.Font.Bangers, DICE[math.random(#DICE)], -6
	t.TextColor3 = Color3.fromHex(if fuerte then "ff6a3d" else "f7c531")
	local u = Instance.new("UIStroke")
	u.Thickness, u.Color = 3, Color3.fromHex("1b1620")
	u.Parent = t
	t.Parent = b
	b.Parent = q
	q.Parent = Workspace
end

local MANCHAS: { Part } = {}
local function pintura(j: Player, puntos: { Vector3 })
	local m = mano(j)
	if not m then
		return
	end
	for _, p in puntos do
		local d = p - m.Position
		if d.Magnitude < 1 then
			continue
		end
		local col = color()
		local raya = adorno(Vector3.new(0.14, 0.14, d.Magnitude), col, 0.08)
		raya.CFrame = CFrame.lookAt(m.Position + d / 2, p)
		raya.Parent = Workspace
		local mancha = adorno(Vector3.one * (0.5 + math.random() * 0.5), col, 2.5)
		mancha.Shape, mancha.Position = Enum.PartType.Ball, p
		mancha.Parent = Workspace
		table.insert(MANCHAS, mancha)
		if #MANCHAS > 40 then
			(table.remove(MANCHAS, 1) :: Part):Destroy()
		end
	end
end

local function canonazo(o: Vector3, dir: Vector3)
	for _ = 1, 14 do
		local q = adorno(Vector3.new(0.5, 0.06, 0.35), color(), 0.9)
		q.Anchored = false
		q.CFrame = CFrame.new(o + dir * 2.5) * CFrame.Angles(math.random() * 6, math.random() * 6, 0)
		q.AssemblyLinearVelocity = (dir + Vector3.new(math.random() - 0.5, math.random() - 0.4, math.random() - 0.5) * 0.6) * (40 + math.random() * 50)
		q.AssemblyAngularVelocity = Vector3.new(math.random(), math.random(), math.random()) * 20
		q.Parent = Workspace
	end
end

-- la chancla que va y regresa; mientras vuela no se ve en la mano
type Chancla = { m: Model, de: Player, p: Vector3, v: Vector3, t: number, regresa: number? }
local C: { [number]: Chancla } = {}
local function enMano(j: Player, ver: boolean)
	local m = j.Character and j.Character:FindFirstChild("ArmaIzcalli")
	if m and j:GetAttribute("Arma") == "chancla" then
		for _, q in m:GetDescendants() do
			if q:IsA("BasePart") then
				q.Transparency = if ver then 0 else 1
			end
		end
	end
end
local function tiraChancla(id: number, p: Vector3, v: Vector3, de: Player)
	local m = Instance.new("Model")
	local base = adorno(Vector3.one * 0.2, Color3.new(1, 1, 1), 7)
	base.Transparency, base.Position = 1, p
	base.Parent = m
	m.PrimaryPart = base
	m.Parent = Workspace
	C[id] = { m = m, de = de, p = p, v = v, t = 0, regresa = nil }
	enMano(de, false)
	task.spawn(function()
		local h = Mallas.modelo("chancla")
		if h and base.Parent then
			Mallas.pega(h, base, ES * 1.5, CFrame.identity, nil, m)
		end
	end)
end
local function guardaChancla(id: number)
	local q = C[id]
	if q then
		C[id] = nil
		q.m:Destroy()
		enMano(q.de, true)
	end
end

-- ---------- noqueado ----------
local koHasta: number? = nil
local function levanta()
	koHasta = nil
	local h = partes(yo)
	if h then
		h.PlatformStand = false
		h:ChangeState(Enum.HumanoidStateType.GettingUp)
	end
end
yo.CharacterAdded:Connect(function()
	koHasta = nil
end)

local avisaRecarga: (number) -> () = function() end
local golpeo: { [Player]: number } = {} -- cuándo tiró el último golpe cada quien, para mover el brazo
Players.PlayerRemoving:Connect(function(j)
	golpeo[j] = nil
end)

Remoto.OnClientEvent:Connect(function(que, a, b, c, d)
	if que == "pega" then
		if a then
			golpeo[a] = os.clock()
		end
	elseif que == "golpe" then
		letrero(a, b)
	elseif que == "pinta" then
		if a then
			pintura(a, b)
		end
	elseif que == "confeti" then
		canonazo(b, c)
	elseif que == "chancla" then
		if d then
			tiraChancla(a, b, c, d)
		end
	elseif que == "vuelve" then
		local q = C[a]
		if q then
			q.p, q.regresa = b, c
		end
	elseif que == "guarda" then
		guardaChancla(a)
	elseif que == "recarga" then
		avisaRecarga(a)
	elseif que == "noquea" then
		koHasta = os.clock() + a
		local _, r = partes(yo)
		if r then
			r.AssemblyAngularVelocity = r.CFrame.RightVector * 7 -- se va de espaldas
		end
	elseif que == "levanta" then
		levanta()
	elseif que == "sale" then
		local m, patas = perro(if type(d) == "string" then d else "")
		if m then
			local fin = cayo[a]
			P[a] = { m = m, patas = patas, p = fin or b, v = c, t = 0, corre = fin ~= nil, g = math.random() * 6.28, s = math.random() * 6 }
		end
		cayo[a] = nil
	elseif que == "explota" then
		confeti(b)
		local q = P[a]
		if q then
			q.corre, q.p, q.t, q.g = true, b, 0, math.random() * 6.28
		else
			cayo[a] = b
			task.delay(5, function()
				cayo[a] = nil
			end)
		end
	elseif que == "empuja" then
		local ch = yo.Character
		local r = ch and ch:FindFirstChild("HumanoidRootPart")
		local h = ch and ch:FindFirstChildOfClass("Humanoid")
		if r and r:IsA("BasePart") and h then
			h:ChangeState(Enum.HumanoidStateType.Freefall)
			local v = r.AssemblyLinearVelocity
			local va = Vector3.new(v.X, math.max(v.Y, 0), v.Z) + a
			r.AssemblyLinearVelocity = va
			if a.Magnitude > 15 * ES then
				yo:SetAttribute("Empuje", va + Vector3.new(0, math.random() * 0.01, 0)) -- siempre distinto, para que avise
				r.AssemblyAngularVelocity = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 24
			end
		end
	end
end)

RunService.Heartbeat:Connect(function(dt)
	for id, q in P do
		q.t += dt
		if q.corre then
			-- corre por el piso cinco segundos
			q.g += math.sin(q.t * 3 + q.s) * dt * 1.6
			local f = Vector3.new(math.sin(q.g), 0, math.cos(q.g))
			q.p += f * 7 * ES * dt
			local rp = RaycastParams.new()
			rp.FilterDescendantsInstances = { q.m }
			local r = Workspace:Raycast(q.p + Vector3.new(0, 4, 0), Vector3.new(0, -14, 0), rp)
			if r then
				q.p = r.Position
			end
			q.m:PivotTo(CFrame.lookAt(q.p + Vector3.new(0, math.abs(math.sin(q.t * 18)) * 0.5, 0), q.p + f) * CFrame.Angles(math.sin(q.t * 18) * 0.14, 0, 0))
		else
			q.v -= Vector3.new(0, A.gravedad * ES * dt, 0)
			q.p += q.v * dt
			q.m:PivotTo(CFrame.lookAt(q.p, q.p + q.v) * CFrame.Angles(math.sin(q.t * 22) * 0.15, 0, 0))
		end
		for _, w in q.patas do
			w.w.C0 = w.base * CFrame.Angles(math.sin(q.t * 18 + w.fase) * 0.7, 0, 0) * (w.w:GetAttribute("Centro") :: CFrame)
		end
		if q.t > 5 then
			q.m:Destroy()
			P[id] = nil
		end
	end
end)

RunService.Heartbeat:Connect(function(dt)
	for id, q in C do
		q.t += dt
		local vel = q.regresa
		if vel then
			local _, r = partes(q.de)
			local d = if r then r.Position - q.p else Vector3.zero
			if d.Magnitude < 3 then
				guardaChancla(id)
				continue
			end
			q.v = d.Unit * vel
		end
		if q.t > 6 then
			guardaChancla(id)
			continue
		end
		q.p += q.v * dt
		q.m:PivotTo(CFrame.new(q.p) * CFrame.Angles(0, q.t * 22, 0))
	end
	local ko = koHasta
	if ko then
		local h = partes(yo)
		if os.clock() > ko + 1.5 then
			levanta() -- por si nunca llegó el aviso del servidor
		elseif h then
			h.PlatformStand = true -- el gancho lo quita al soltarse
		end
	end
end)

-- ---------- lo que se trae puesto ----------
-- en la mano: el arma apunta hacia donde apunta el brazo, así que al levantarlo queda al frente
local MANO: { [string]: number } = { bat = 0.9, chancla = 0.6, confeti = 0, pintura = 0 }
local function quita(c: Model)
	for _, q in c:GetChildren() do
		if q.Name == "ArmaIzcalli" then
			q:Destroy()
		end
	end
end
local function viste(j: Player)
	local c = j.Character
	if not c then
		return
	end
	quita(c)
	local id = j:GetAttribute("Arma")
	if type(id) ~= "string" or (id ~= "lanza" and not MANO[id]) then
		return
	end
	local h = Mallas.modelo(id)
	if not h or j:GetAttribute("Arma") ~= id or j.Character ~= c then
		return
	end
	local a: Instance?
	local desde: CFrame
	if id == "lanza" then
		a, desde = c:FindFirstChild("UpperTorso") or c:FindFirstChild("Torso"), CFrame.new(1.15, 1.25, -0.5)
	else
		a = mano(j)
		desde = CFrame.new(0, if a and a.Name == "Right Arm" then -1 else -0.15, 0) * CFrame.Angles(-math.pi / 2 + MANO[id], 0, 0)
	end
	if not a or not a:IsA("BasePart") then
		return
	end
	quita(c)
	local m = Instance.new("Model")
	m.Name = "ArmaIzcalli"
	Mallas.pega(h, a, ES * 1.15, desde, nil, m)
	m.Parent = c
end
local function sigue(j: Player)
	j:GetAttributeChangedSignal("Arma"):Connect(function()
		viste(j)
	end)
	j.CharacterAppearanceLoaded:Connect(function()
		viste(j)
	end)
	viste(j)
end
Players.PlayerAdded:Connect(sigue)
for _, j in Players:GetPlayers() do
	task.spawn(sigue, j)
end

-- el brazo derecho: tira el golpe, o se queda al frente con el confeti y la pintura.
-- Va en PreSimulation porque ahí la animación ya puso su postura y todavía se puede cambiar
local function giro(c: Model, parte: string, nombre: string, cf: CFrame)
	local p = c:FindFirstChild(parte)
	local m = p and p:FindFirstChild(nombre)
	if m and (m:IsA("Motor6D") or m.ClassName == "AnimationConstraint") then
		(m :: any).Transform = cf
	end
end
RunService.PreSimulation:Connect(function()
	local ahora = os.clock()
	for _, j in Players:GetPlayers() do
		local id, c = j:GetAttribute("Arma"), j.Character
		if not c or type(id) ~= "string" or id == "lanza" or j:GetAttribute("Noqueado") then
			continue
		end
		local h = partes(j)
		if not h or h.SeatPart then
			continue
		end
		local k = (ahora - (golpeo[j] or -1e9)) / 0.26
		local ang: number
		if k < 1 then
			ang = if id == "puno" then 1.55 * math.sin(math.pi * k) else 2.6 - 2 * k
		elseif id == "confeti" or id == "pintura" then
			ang = math.pi / 2
		else
			continue
		end
		if c:FindFirstChild("RightUpperArm") then
			giro(c, "RightUpperArm", "RightShoulder", CFrame.Angles(ang, 0, 0))
			giro(c, "RightLowerArm", "RightElbow", CFrame.identity)
			giro(c, "RightHand", "RightWrist", CFrame.identity)
		else
			giro(c, "Torso", "Right Shoulder", CFrame.Angles(0, 0, ang)) -- en R6 el hombro gira sobre Z
		end
	end
end)

-- ---------- Aguante ----------
-- abajo al centro, encima del menú, del letrero de estado y del botón de la fianza
local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.DisplayOrder = "Aguante", false, -1
gui.Parent = yo:WaitForChild("PlayerGui")
local TINTA = Color3.fromHex("1b1620")
local barra = Instance.new("Frame")
barra.AnchorPoint, barra.Position, barra.Size = Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -164), UDim2.fromOffset(200, 12)
barra.BackgroundColor3, barra.BorderSizePixel, barra.Visible = Color3.fromHex("f6ecd2"), 0, false
local orilla = Instance.new("UIStroke")
orilla.Thickness, orilla.Color = 3, TINTA
orilla.Parent = barra
local lleno = Instance.new("Frame")
lleno.BorderSizePixel, lleno.Size = 0, UDim2.fromScale(1, 1)
lleno.Parent = barra
barra.Parent = gui
local dice = Instance.new("TextLabel")
dice.AnchorPoint, dice.Position, dice.Size = Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -180), UDim2.fromOffset(240, 24)
dice.BackgroundTransparency, dice.Font, dice.TextSize, dice.Text = 1, Enum.Font.Bangers, 22, ""
dice.TextColor3 = Color3.fromHex("f6ecd2")
local filo = Instance.new("UIStroke")
filo.Thickness, filo.Color = 2, TINTA
filo.Parent = dice
dice.Parent = gui
local nRecarga, recargando = 0, false
local function refresca()
	local v = yo:GetAttribute("Aguante")
	local k = math.clamp((if type(v) == "number" then v else 100) / 100, 0, 1)
	barra.Visible = k < 1
	lleno.Size = UDim2.fromScale(k, 1)
	lleno.BackgroundColor3 = Color3.fromHex(if k < 0.35 then "e2442f" else "f7c531")
	dice.Text = if yo:GetAttribute("Noqueado") then "¡Fuera de combate!" elseif recargando then "Recargando" else ""
end
yo:GetAttributeChangedSignal("Aguante"):Connect(refresca)
yo:GetAttributeChangedSignal("Noqueado"):Connect(refresca)
refresca()
avisaRecarga = function(seg: number)
	nRecarga += 1
	local este = nRecarga
	recargando = true
	refresca()
	task.delay(seg, function()
		if este == nRecarga then
			recargando = false
			refresca()
		end
	end)
end

-- ---------- controles ----------
local BOTON: { [string]: string } = { puno = "¡Pum!", bat = "¡Zas!", chancla = "Lanzar", confeti = "¡Fiesta!", pintura = "Pintar", lanza = "¡Guau!" }
local ALCANCE: { [string]: number } = { chancla = 26, confeti = 12, pintura = 70 } -- metros; solo para saber qué hay bajo la mira

local function apunta(): Vector3?
	local cam, h, r = Workspace.CurrentCamera, partes(yo)
	if not cam or not h or not r then
		return nil
	end
	local dir = cam.CFrame.LookVector.Unit
	local id = yo:GetAttribute("Arma")
	local al = if type(id) == "string" then ALCANCE[id] else nil
	if al then
		-- la cámara va atrás y arriba: se busca qué hay bajo la mira y se apunta ahí desde el cuerpo
		local rp = RaycastParams.new()
		rp.FilterType = Enum.RaycastFilterType.Exclude
		rp.FilterDescendantsInstances = { h.Parent :: Instance }
		local desde = cam.CFrame.Position + dir * (cam.CFrame.Position - r.Position).Magnitude
		local q = Workspace:Raycast(desde, dir * al * ES, rp)
		local d = (if q then q.Position else desde + dir * al * ES) - (r.Position + Vector3.new(0, 1.5, 0))
		if d.Magnitude > 3 and d:Dot(dir) > 0 then
			dir = d.Unit
		end
	end
	-- el cuerpo voltea hacia donde ataca
	local plano = Vector3.new(dir.X, 0, dir.Z)
	if id ~= "lanza" and plano.Magnitude > 0.1 and not h.SeatPart and h.FloorMaterial ~= Enum.Material.Air then
		r.CFrame = CFrame.lookAt(r.Position, r.Position + plano)
	end
	return dir
end

local apretado, desdeMira = false, 0
local function suelta()
	if apretado then
		apretado = false
		Remoto:FireServer("suelta")
	end
end
local function dispara(_: string, s: Enum.UserInputState): Enum.ContextActionResult
	if s == Enum.UserInputState.Begin then
		local dir = if koHasta then nil else apunta()
		if dir then
			Remoto:FireServer("dispara", dir)
			apretado, desdeMira = yo:GetAttribute("Arma") == "pintura", 0
		end
	elseif s == Enum.UserInputState.End or s == Enum.UserInputState.Cancel then
		suelta()
	end
	return Enum.ContextActionResult.Pass
end
-- mientras se mantiene apretado con la pintura, el servidor dispara solo; aquí nada más se le dice hacia dónde
RunService.Heartbeat:Connect(function(dt)
	if not apretado then
		return
	end
	desdeMira += dt
	if koHasta then
		suelta()
	elseif desdeMira >= 0.1 then
		desdeMira = 0
		local dir = apunta()
		if dir then
			Remoto:FireServer("mira", dir)
		end
	end
end)

local puesto = false
local function botones()
	suelta()
	local id = yo:GetAttribute("Arma")
	if type(id) == "string" then
		if not puesto then
			puesto = true
			ContextActionService:BindAction("Disparar", dispara, true, Enum.UserInputType.MouseButton1, Enum.KeyCode.ButtonR2, Enum.KeyCode.G)
			ContextActionService:SetPosition("Disparar", UDim2.new(1, -240, 1, -170))
		end
		ContextActionService:SetTitle("Disparar", BOTON[id] or "Atacar")
	elseif puesto then
		puesto = false
		ContextActionService:UnbindAction("Disparar")
	end
end
yo:GetAttributeChangedSignal("Arma"):Connect(botones)
botones()

local function elige(cual: string)
	task.spawn(function()
		Pide:InvokeServer("arma", cual) -- si no la tiene, el servidor manda el aviso
	end)
end
-- botón Arma del teléfono y cruceta: la siguiente que tengas
ContextActionService:BindAction("Arma", function(_, s)
	if s == Enum.UserInputState.Begin then
		elige("sigue")
	end
	return Enum.ContextActionResult.Sink
end, true, Enum.KeyCode.DPadUp)
ContextActionService:SetTitle("Arma", "Arma")
-- en tableta el botón de saltar de Roblox es más grande: los demás se recorren
local function acomoda()
	local cam = Workspace.CurrentCamera
	local s = if cam then cam.ViewportSize else Vector2.zero
	local k = if math.min(s.X, s.Y) > 500 then 80 else 0
	ContextActionService:SetPosition("Arma", UDim2.new(1, -100, 1, if k > 0 then -290 else -240))
	if puesto then
		ContextActionService:SetPosition("Disparar", UDim2.new(1, -240 - k, 1, -170))
	end
end
acomoda()
if Workspace.CurrentCamera then
	Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(acomoda)
end
yo:GetAttributeChangedSignal("Arma"):Connect(function()
	task.defer(acomoda)
end)
local TECLAS: { [Enum.KeyCode]: string } = {
	[Enum.KeyCode.One] = "puno",
	[Enum.KeyCode.Two] = "bat",
	[Enum.KeyCode.Three] = "chancla",
	[Enum.KeyCode.Four] = "confeti",
	[Enum.KeyCode.Five] = "pintura",
	[Enum.KeyCode.Six] = "lanza",
}
ContextActionService:BindAction("ArmaTeclas", function(_, s, o)
	local id = TECLAS[o.KeyCode]
	if s == Enum.UserInputState.Begin and id then
		elige(id)
	end
	return Enum.ContextActionResult.Sink
end, false, Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three, Enum.KeyCode.Four, Enum.KeyCode.Five, Enum.KeyCode.Six)

--!strict
-- Lanzachihuahuas del lado de quien mira: el tubo al hombro, los chihuahuas que vuelan y los que salen corriendo muy dignos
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

Remoto.OnClientEvent:Connect(function(que, a, b, c, d)
	if que == "sale" then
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
			r.AssemblyLinearVelocity = Vector3.new(v.X, math.max(v.Y, 0), v.Z) + a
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

-- ---------- el tubo al hombro ----------
local function viste(j: Player)
	local c = j.Character
	local to = c and (c:FindFirstChild("UpperTorso") or c:FindFirstChild("Torso"))
	local ya = c and c:FindFirstChild("LanzaIzcalli")
	if ya then
		ya:Destroy()
	end
	if not c or not to or not to:IsA("BasePart") or j:GetAttribute("Arma") ~= "lanza" then
		return
	end
	local h = Mallas.modelo("lanza")
	if h and j:GetAttribute("Arma") == "lanza" and j.Character == c then
		local otra = c:FindFirstChild("LanzaIzcalli")
		if otra then
			otra:Destroy()
		end
		local m = Instance.new("Model")
		m.Name = "LanzaIzcalli"
		Mallas.pega(h, to, ES * 1.15, CFrame.new(1.15, 1.25, -0.5), nil, m)
		m.Parent = c
	end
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

-- ---------- controles ----------
local function dispara(_: string, s: Enum.UserInputState): Enum.ContextActionResult
	local cam = Workspace.CurrentCamera
	if s == Enum.UserInputState.Begin and cam then
		Remoto:FireServer("dispara", cam.CFrame.LookVector.Unit)
	end
	return Enum.ContextActionResult.Pass
end
yo:GetAttributeChangedSignal("Arma"):Connect(function()
	if yo:GetAttribute("Arma") == "lanza" then
		ContextActionService:BindAction("Disparar", dispara, true, Enum.UserInputType.MouseButton1, Enum.KeyCode.ButtonR2, Enum.KeyCode.F)
		ContextActionService:SetTitle("Disparar", "¡Guau!")
		ContextActionService:SetPosition("Disparar", UDim2.new(1, -240, 1, -170))
	else
		ContextActionService:UnbindAction("Disparar")
	end
end)
ContextActionService:BindAction("Lanza", function(_, s)
	if s == Enum.UserInputState.Begin then
		task.spawn(function()
			Pide:InvokeServer("arma")
		end)
	end
	return Enum.ContextActionResult.Sink
end, true, Enum.KeyCode.One, Enum.KeyCode.DPadUp)
ContextActionService:SetTitle("Lanza", "Arma")
ContextActionService:SetPosition("Lanza", UDim2.new(1, -100, 1, -240))

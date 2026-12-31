--!strict
-- La mascota puesta en Cajas camina contigo. Cada teléfono dibuja las de quienes están cerca: el servidor solo dice cuál trae cada quien.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Catalogo = require(Compartido:WaitForChild("Catalogo"))
local Mallas = require(Compartido:WaitForChild("Mallas"))

local ES = Config.E * 1.55 -- un poco más grandes que de verdad, igual que en el navegador
local LEJOS = 90 * Config.E
type Animal = { id: string, base: Part, patas: { Mallas.Pata }, p: Vector3, g: number, vel: number, paso: number }
local A: { [Player]: Animal } = {}

local function quita(j: Player)
	local a = A[j]
	if a then
		A[j] = nil
		a.base:Destroy()
	end
end

local function arma(j: Player, id: string, donde: Vector3)
	quita(j)
	local base = Instance.new("Part")
	base.Name = "MascotaIzcalli"
	base.Size, base.Transparency = Vector3.one * 0.4, 1
	base.Anchored, base.CanCollide, base.CanQuery, base.CanTouch = true, false, false, false
	base.CFrame = CFrame.new(donde)
	base.Parent = Workspace
	local a: Animal = { id = id, base = base, patas = {}, p = donde, g = 0, vel = 0, paso = 0 }
	A[j] = a
	task.spawn(function()
		local patas = Mallas.animal(id, base, ES, function()
			return A[j] == a
		end)
		if patas then
			a.patas = patas
		end
	end)
end

local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Exclude
rp.RespectCanCollide = true

RunService.Heartbeat:Connect(function(dt)
	dt = math.min(dt, 0.1)
	local mio = Players.LocalPlayer.Character
	local aqui = if mio then mio:GetPivot().Position else Vector3.zero
	local gente = {}
	for _, j in Players:GetPlayers() do
		if j.Character then
			table.insert(gente, j.Character :: Instance)
		end
	end
	rp.FilterDescendantsInstances = gente
	for _, j in Players:GetPlayers() do
		local c = j.Character
		local r = c and c:FindFirstChild("HumanoidRootPart")
		local h = c and c:FindFirstChildOfClass("Humanoid")
		local id = (j:GetAttribute("Mascota") :: string?) or ""
		-- lejos de ti no se dibuja
		if not r or not r:IsA("BasePart") or not h or h.Health <= 0 or not Catalogo.Cosas[id] or (aqui - r.Position).Magnitude > LEJOS then
			quita(j)
			continue
		end
		local lado = r.CFrame.RightVector * 1.1 * Config.E - r.CFrame.LookVector * 0.9 * Config.E
		local meta = r.Position + Vector3.new(lado.X, 0, lado.Z)
		local a = A[j]
		if not a or a.id ~= id then
			arma(j, id, meta)
			continue
		end
		local as = h.SeatPart
		if as and as.Parent then
			-- va contigo: en moto atrás, con las patas de adelante en tus hombros; en auto, en el techo
			local F = (Config.Autos :: any)[as.Parent:GetAttribute("Tipo")]
			local ch = as.Parent:FindFirstChild("Chasis")
			if F and ch and ch:IsA("BasePart") then
				local v = ch.AssemblyLinearVelocity.Magnitude
				a.paso += dt * (4 + v * 0.1)
				local mece = math.sin(a.paso * 1.7) * math.min(0.12, v * 0.0015)
				local en = if F.moto then CFrame.new(0, (0.92 - F.centro) * Config.E, 0.78 * Config.E) * CFrame.Angles(0.95 + mece, 0, mece) else CFrame.new(0, (F.alto - F.centro + 0.02) * Config.E, 0.1 * Config.E) * CFrame.Angles(mece, 0, mece * 0.6)
				a.base.CFrame = ch.CFrame * en
				a.p, a.vel = ch.Position, 0
				for i, q in a.patas do
					q.w.C0 = q.base * CFrame.Angles(if F.moto then 0.5 else math.sin(a.paso + i) * 0.12, 0, 0) * (q.w:GetAttribute("Centro") :: CFrame)
				end
				continue
			end
		end
		local d = Vector3.new(meta.X - a.p.X, 0, meta.Z - a.p.Z)
		local lejos = d.Magnitude
		if lejos > 14 * Config.E or math.abs(meta.Y - a.p.Y) > 12 * Config.E then
			a.p, lejos = meta, 0
		end
		-- arranca cuando te alejas y se detiene cerca, sin temblar
		local quiere = if lejos > 0.5 * Config.E or a.vel > 2 then math.min(lejos * 3.2, 34) else 0
		if lejos < 0.12 * Config.E then
			quiere = 0
		end
		a.vel += (quiere - a.vel) * math.min(1, dt * 7)
		if lejos > 0.05 then
			a.p += d.Unit * math.min(a.vel * dt, lejos)
		end
		local mira = if a.vel > 1 then math.atan2(-d.X, -d.Z) else math.atan2(-r.CFrame.LookVector.X, -r.CFrame.LookVector.Z)
		local dg = (mira - a.g + math.pi) % (2 * math.pi) - math.pi
		a.g += dg * math.min(1, dt * (if a.vel > 1 then 10 else 3))
		local piso = Workspace:Raycast(Vector3.new(a.p.X, r.Position.Y + 2, a.p.Z), Vector3.new(0, -14 * Config.E, 0), rp)
		local y = if piso then piso.Position.Y else r.Position.Y - 3
		a.p = Vector3.new(a.p.X, a.p.Y + (y - a.p.Y) * math.min(1, dt * 14), a.p.Z)
		a.paso += a.vel * dt * 2.6
		local brinco = math.abs(math.sin(a.paso)) * math.min(1, a.vel / 12) * 0.16
		a.base.CFrame = CFrame.new(a.p + Vector3.new(0, brinco, 0)) * CFrame.Angles(0, a.g, 0)
		local abre = math.min(1, a.vel / 10) * 0.65
		for _, q in a.patas do
			q.w.C0 = q.base * CFrame.Angles(math.sin(a.paso + q.fase) * abre, 0, 0) * (q.w:GetAttribute("Centro") :: CFrame)
		end
	end
end)
Players.PlayerRemoving:Connect(quita)

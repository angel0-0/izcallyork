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
local Patas = require(Compartido:WaitForChild("Patas"))

local ES = Config.E * 1.55 -- un poco más grandes que de verdad, igual que en el navegador
local LEJOS = 90 * Config.E
type Pata = { w: Weld, base: CFrame, fase: number }
type Animal = { id: string, base: Part, patas: { Pata }, p: Vector3, g: number, vel: number, paso: number, lista: boolean }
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
	local a: Animal = { id = id, base = base, patas = {}, p = donde, g = 0, vel = 0, paso = 0, lista = false }
	A[j] = a
	task.spawn(function()
		local P = (Patas :: any)[id]
		local cu, de, tr = Mallas.modelo(id .. "_cuerpo"), Mallas.modelo(id .. "_del"), Mallas.modelo(id .. "_tra")
		if not P or not cu or not de or not tr or A[j] ~= a then
			return
		end
		Mallas.pega(cu, base, ES, CFrame.identity, nil, base)
		for k, h in { del = de, tra = tr } :: { [string]: any } do
			for _, l in { -1, 1 } do
				local q = P[k]
				local caja = Instance.new("Model")
				local en = CFrame.new(Vector3.new(q.X * l, q.Y, q.Z) * ES)
				Mallas.pega(h, base, ES, en, nil, caja)
				for _, w in caja:GetDescendants() do
					if w:IsA("Weld") then
						-- trote: se mueven juntas las patas cruzadas
						table.insert(a.patas, { w = w, base = en, fase = if (k == "del") == (l == 1) then 0 else math.pi })
						w:SetAttribute("Centro", en:ToObjectSpace(w.C0))
					end
				end
				caja.Parent = base
			end
		end
		a.lista = true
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
		-- en un vehículo se queda esperando, y lejos de ti no se dibuja
		if not r or not r:IsA("BasePart") or not h or h.SeatPart or h.Health <= 0 or not Catalogo.Cosas[id] or (aqui - r.Position).Magnitude > LEJOS then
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

--!strict
-- Buscado de 0 a 5 estrellas. Otros módulos llaman Buscado.falta(j, cuantas, motivo); aquí se cuentan, bajan solas al perderse
-- de la policía y, si casi nadie juega de Policías, salen patrullas a pie. El arresto lo decide Robos, que requiere a este módulo
-- (nunca al revés). El teléfono solo ve los atributos "Estrellas" y "Buscado".
local CollectionService = game:GetService("CollectionService")
local PathfindingService = game:GetService("PathfindingService")
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.Compartido.Config)
local Aviso: RemoteEvent = ReplicatedStorage.Remotos.Aviso

local ES = Config.E
local MAX = 5
local BAJA = 40 -- segundos sin faltas y sin policía cerca para perder una estrella
local CERCA = 45 * ES
local REPITE = 8 -- segundos en que el mismo motivo no vuelve a sumar: tres tiros seguidos son un solo pleito
local P = {
	desde = 2, -- estrellas para que salga una patrulla
	policias = 2, -- con esta cantidad de personas en Policías ya no salen
	tope = 6, -- en todo el servidor
	porPersona = 3,
	dura = 90,
	descansa = 45, -- más que BAJA: tras una vuelta completa hay tiempo de perder una estrella
	vel = 21, -- entre caminar (15) y correr (24)
	min = 35 * ES,
	max = 55 * ES,
}
local PISO = { Calle = true, Banqueta = true, Andador = true, Raya = true, Suelo = true } :: { [string]: boolean } -- piezas de genera.mjs

type Estado = { n: number, libre: number, botin: boolean, motivos: { [string]: number }, sale: number? }
type Agente = { m: Model, h: Humanoid, r: BasePart, j: Player, fin: number, ruta: { PathWaypoint }?, i: number, pide: boolean, sig: number, antes: Vector3, quieto: number }
local E: { [Player]: Estado } = {}
local pendiente: { [number]: number } = {} -- estrellas de quien salió: al volver a este servidor las recupera
local A: { Agente } = {}
local azar = Random.new()
local casa: Folder? = nil
local Buscado = {}

local function raiz(j: Player): BasePart?
	local c = j.Character
	local r = c and c:FindFirstChild("HumanoidRootPart")
	local h = c and c:FindFirstChildOfClass("Humanoid")
	return if r and r:IsA("BasePart") and h and h.Health > 0 then r else nil
end

local function estado(j: Player): Estado
	local e = E[j]
	if not e then
		e = { n = pendiente[j.UserId] or 0, libre = 0, botin = false, motivos = {}, sale = nil }
		pendiente[j.UserId] = nil
		E[j] = e
	end
	return e
end

local function publica(j: Player, e: Estado)
	j:SetAttribute("Estrellas", e.n)
	j:SetAttribute("Buscado", if e.n > 0 or e.botin then true else nil)
end

local function retira(j: Player)
	for i = #A, 1, -1 do
		if A[i].j == j then
			A[i].m:Destroy()
			table.remove(A, i)
		end
	end
end

function Buscado.nivel(j: Player): number
	local e = E[j]
	-- quien acaba de volver y todavía no termina de entrar ya cuenta con las suyas
	return if e then e.n else pendiente[j.UserId] or 0
end

-- Suma estrellas. Con motivo, repetirlo en pocos segundos solo reinicia la espera para que bajen.
function Buscado.falta(j: Player, cuantas: number?, motivo: string?)
	local n = math.floor(cuantas or 1)
	-- las faltas de Policías no llevan estrellas; en galeras ya se está pagando
	if j.Parent ~= Players or n ~= n or n < 1 or j:GetAttribute("Preso") ~= nil or (j.Team and j.Team.Name == "Policias") then
		return
	end
	local e, ahora = estado(j), os.clock()
	e.libre = 0
	if motivo then
		if ahora - (e.motivos[motivo] or -1e9) < REPITE then
			return
		end
		e.motivos[motivo] = ahora
	end
	local antes = e.n
	e.n = math.min(MAX, e.n + n)
	if e.n ~= antes then
		publica(j, e)
		Aviso:FireClient(j, if e.n == 1 then "Te buscan: 1 estrella. Aléjate de la policía." else `Te buscan: {e.n} estrellas. Aléjate de la policía.`)
	end
end

-- Robos avisa si trae botín: también así se le puede perseguir
function Buscado.botin(j: Player, trae: boolean)
	if not trae and not E[j] then
		return
	end
	local e = estado(j)
	e.botin = trae
	publica(j, e)
end

function Buscado.limpia(j: Player)
	pendiente[j.UserId] = nil
	retira(j)
	local e = E[j]
	if e then
		e.n, e.libre, e.motivos, e.sale = 0, 0, {}, nil
		publica(j, e)
	end
end

function Buscado.entra(j: Player)
	publica(j, estado(j))
end

function Buscado.sale(j: Player)
	retira(j)
	local e = E[j]
	if e and e.n > 0 then
		pendiente[j.UserId] = e.n
	end
	E[j] = nil
end

-- ¿la alcanza una patrulla de las que vienen por esta persona?
function Buscado.patrullaCerca(j: Player, radio: number): boolean
	local r = raiz(j)
	if r then
		for _, a in A do
			if a.j == j and a.r.Parent and (a.r.Position - r.Position).Magnitude < radio then
				return true
			end
		end
	end
	return false
end

-- ---------- patrullas a pie ----------
local AZUL, OSCURO, TINTA = Color3.fromHex("1f3f7a"), Color3.fromHex("17233f"), Color3.fromHex("1b1620")
local PIEL = { "c98f62", "a86f45", "e0ac7e", "8a5a3a" }

local function pieza(m: Model, nombre: string, tam: Vector3, color: Color3, cf: CFrame): Part
	local p = Instance.new("Part")
	p.Name, p.Size, p.Color, p.CFrame = nombre, tam, color, cf
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.CanTouch = false -- así no se sienta en un vehículo al rozarlo
	p.CanCollide = false -- el Humanoid vuelve sólidos el torso y la cabeza
	p.CollisionGroup = "Patrulla"
	p.Parent = m
	return p
end
local function une(nombre: string, a: BasePart, b: BasePart, c0: CFrame, c1: CFrame)
	local w = Instance.new("Motor6D")
	w.Name, w.Part0, w.Part1, w.C0, w.C1 = nombre, a, b, c0, c1
	w.Parent = a
end

local function arma(lugar: CFrame): (Model, Humanoid, BasePart)
	local m = Instance.new("Model")
	m.Name = "Patrulla"
	local piel = Color3.fromHex(PIEL[azar:NextInteger(1, #PIEL)])
	local r = pieza(m, "HumanoidRootPart", Vector3.new(2, 2, 1), AZUL, lugar)
	r.Transparency = 1
	local to = pieza(m, "Torso", Vector3.new(2, 2, 1), AZUL, lugar)
	local ca = pieza(m, "Head", Vector3.new(1.2, 1.2, 1.2), piel, lugar * CFrame.new(0, 1.6, 0))
	une("RootJoint", r, to, CFrame.identity, CFrame.identity)
	une("Neck", to, ca, CFrame.new(0, 1, 0), CFrame.new(0, -0.6, 0))
	for _, l in { -1, 1 } do
		local lado = if l < 0 then "Left" else "Right"
		local br = pieza(m, lado .. " Arm", Vector3.new(1, 2, 1), AZUL, lugar * CFrame.new(1.5 * l, 0, 0))
		une(lado .. " Shoulder", to, br, CFrame.new(1.5 * l, 0.5, 0), CFrame.new(0, 0.5, 0))
		local pi = pieza(m, lado .. " Leg", Vector3.new(1, 2, 1), OSCURO, lugar * CFrame.new(0.5 * l, -2, 0))
		une(lado .. " Hip", to, pi, CFrame.new(0.5 * l, -1, 0), CFrame.new(0, 1, 0))
	end
	-- gorra, visera, lentes y cinturón
	for _, q in {
		{ ca, Vector3.new(1.35, 0.45, 1.35), OSCURO, CFrame.new(0, 0.65, 0) },
		{ ca, Vector3.new(1.2, 0.12, 0.6), TINTA, CFrame.new(0, 0.45, -0.9) },
		{ ca, Vector3.new(1.05, 0.26, 0.12), TINTA, CFrame.new(0, 0.14, -0.6) },
		{ to, Vector3.new(2.06, 0.25, 1.06), TINTA, CFrame.new(0, -0.8, 0) },
	} :: { { any } } do
		local p = pieza(m, "Adorno", q[2], q[3], q[1].CFrame * q[4])
		p.Massless, p.CastShadow = true, false
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1, w.Parent = q[1], p, p
	end
	local b = Instance.new("BillboardGui")
	b.Size, b.StudsOffsetWorldSpace = UDim2.fromOffset(92, 26), Vector3.new(0, 2.2, 0)
	b.MaxDistance = 90 * ES
	local t = Instance.new("TextLabel")
	t.Size, t.Text, t.Font, t.TextSize = UDim2.fromScale(1, 1), "Patrulla", Enum.Font.Bangers, 20
	t.TextColor3, t.BackgroundColor3, t.BorderSizePixel = Color3.fromHex("f6ecd2"), AZUL, 0
	t.Parent = b
	b.Parent = ca
	local h = Instance.new("Humanoid")
	h.RigType = Enum.HumanoidRigType.R6
	h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	h.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	h.WalkSpeed, h.UseJumpPower, h.JumpHeight, h.BreakJointsOnDeath = P.vel, false, 5, false
	for _, s in { Enum.HumanoidStateType.Dead, Enum.HumanoidStateType.Seated, Enum.HumanoidStateType.FallingDown, Enum.HumanoidStateType.Ragdoll } do
		h:SetStateEnabled(s, false)
	end
	h.Parent = m
	m.PrimaryPart = r
	return m, h, r
end

Buscado.figura = arma -- también viste al custodio de galeras

-- un punto de la calle a cielo abierto, a buena distancia; nil si esta vez no salió
local function lugarCerca(de: Vector3): Vector3?
	for _ = 1, 14 do
		local g, d = azar:NextNumber(0, 2 * math.pi), azar:NextNumber(P.min, P.max)
		local q = Workspace:Raycast(de + Vector3.new(math.sin(g) * d, 250, math.cos(g) * d), Vector3.new(0, -700, 0))
		if q and PISO[q.Instance.Name] then
			return q.Position
		end
	end
	return nil
end

local function manda(j: Player, de: Vector3): boolean
	local p, f = lugarCerca(de), casa
	if not p or not f then
		return false
	end
	local pos = p + Vector3.new(0, 3.3, 0)
	local m, h, r = arma(CFrame.lookAt(pos, Vector3.new(de.X, pos.Y, de.Z)))
	m.Parent = f
	r:SetNetworkOwner(nil) -- la mueve el servidor, no el teléfono más cercano
	CollectionService:AddTag(m, "Patrulla")
	table.insert(A, { m = m, h = h, r = r, j = j, fin = os.clock() + P.dura, ruta = nil, i = 1, pide = false, sig = 0, antes = pos, quieto = 0 })
	return true
end

-- a quién no debe ver el rayo que revisa si el paso está libre
local function estorbos(): { Instance }
	local L: { Instance } = {}
	for _, j in Players:GetPlayers() do
		if j.Character then
			table.insert(L, j.Character)
		end
	end
	for _, n in { "Autos", "Patrullas" } do
		local f = Workspace:FindFirstChild(n)
		if f then
			table.insert(L, f)
		end
	end
	return L
end

local function traza(a: Agente, meta: Vector3)
	a.pide = true
	local ok, ruta = pcall(function(): { PathWaypoint }?
		-- quien va colgado o anda en una azotea se busca desde el suelo que tiene abajo
		if math.abs(meta.Y - a.r.Position.Y) > 8 then
			local ciudad = Workspace:FindFirstChild("Ciudad")
			local suelo = ciudad and ciudad:FindFirstChild("Suelo")
			if suelo then
				local rp = RaycastParams.new()
				rp.FilterType = Enum.RaycastFilterType.Include
				rp.FilterDescendantsInstances = { suelo }
				local q = Workspace:Raycast(meta, Vector3.new(0, -700, 0), rp)
				meta = if q then q.Position + Vector3.new(0, 1, 0) else meta
			end
		end
		local c = PathfindingService:CreatePath({ AgentRadius = 2, AgentHeight = 5, AgentCanJump = true, WaypointSpacing = 6 })
		c:ComputeAsync(a.r.Position, meta)
		return if c.Status == Enum.PathStatus.Success then c:GetWaypoints() else nil
	end)
	a.pide = false
	if not a.r.Parent then
		return
	end
	if ok and ruta and #ruta > 1 then
		-- mientras se calculaba siguió caminando: se retoma en el punto más cercano
		local k, m = 1, math.huge
		for i, w in ruta do
			local d = (w.Position - a.r.Position).Magnitude
			if d < m then
				k, m = i, d
			end
		end
		a.ruta, a.i = ruta, math.min(k + 1, #ruta)
	else
		a.ruta = nil
	end
end

local function camina(a: Agente, dt: number, fuera: { Instance })
	local yo, r = a.r.Position, raiz(a.j)
	if not r or (r.Position - yo).Magnitude < 4.5 then
		a.h:MoveTo(yo)
		a.antes, a.quieto = yo, 0
		return
	end
	local meta = r.Position
	local d = meta - yo
	local ahora = os.clock()
	if ahora >= a.sig and not a.pide then
		a.sig = ahora + 1
		local rp = RaycastParams.new()
		rp.FilterType = Enum.RaycastFilterType.Exclude
		rp.FilterDescendantsInstances = fuera
		rp.RespectCanCollide = true
		if math.abs(d.Y) < 6 and not Workspace:Raycast(yo, d, rp) then
			a.ruta = nil -- la ve: va derecho
		else
			task.spawn(traza, a, meta)
		end
	end
	local ruta = a.ruta
	if ruta then
		while a.i <= #ruta do
			local w = ruta[a.i].Position - yo
			if Vector3.new(w.X, 0, w.Z).Magnitude > 5 then
				break
			end
			if ruta[a.i].Action == Enum.PathWaypointAction.Jump then
				a.h.Jump = true
			end
			a.i += 1
		end
		if a.i <= #ruta then
			meta = ruta[a.i].Position
		else
			a.ruta = nil
		end
	end
	a.h:MoveTo(meta)
	-- atorada con una barda o una banqueta: brinca y busca otro camino
	local v = yo - a.antes
	a.antes = yo
	a.quieto = if d.Magnitude > 7 and Vector3.new(v.X, 0, v.Z).Magnitude < P.vel * dt * 0.2 then a.quieto + dt else 0
	if a.quieto > 1 then
		a.quieto, a.sig = 0, 0
		a.h.Jump = true
	end
end

-- ---------- ciclo ----------
local function hayPolicia(p: Vector3): boolean
	for _, q in Players:GetPlayers() do
		local r = if q.Team and q.Team.Name == "Policias" then raiz(q) else nil
		if r and (r.Position - p).Magnitude < CERCA then
			return true
		end
	end
	for _, a in A do
		if a.r.Parent and (a.r.Position - p).Magnitude < CERCA then
			return true
		end
	end
	return false
end

local function paso(dt: number)
	local ahora = os.clock()
	local policias = 0
	for _, q in Players:GetPlayers() do
		if q.Team and q.Team.Name == "Policias" then
			policias += 1
		end
	end
	for _, j in Players:GetPlayers() do
		local e, r = E[j], raiz(j)
		if not e or e.n < 1 or not r then
			continue -- noqueada no le corre la espera
		end
		e.libre = if hayPolicia(r.Position) then 0 else e.libre + dt
		if e.libre >= BAJA then
			e.libre = 0
			e.n -= 1
			publica(j, e)
			Aviso:FireClient(j, if e.n > 0 then "Las estás perdiendo: una estrella menos." else "Las perdiste. Ya no tienes estrellas.")
		end
		if e.n < P.desde then
			retira(j)
			continue
		end
		if policias >= P.policias or #A >= P.tope then
			continue
		end
		local suyas = 0
		for _, a in A do
			suyas += if a.j == j then 1 else 0
		end
		local sale = e.sale
		if not sale then
			e.sale = ahora + 3 -- un respiro para arrancar
		elseif ahora >= sale and suyas < math.clamp(e.n - 1, 1, P.porPersona) then
			local ok = manda(j, r.Position)
			e.sale = ahora + (if ok then 2.5 else 1)
			if ok and suyas == 0 then
				Aviso:FireClient(j, "Viene una patrulla por ti. ¡Pélate!")
			end
		end
	end
	local fuera = if #A > 0 then estorbos() else {}
	for i = #A, 1, -1 do
		local a = A[i]
		if ahora > a.fin or not a.r:IsDescendantOf(Workspace) then
			local e = E[a.j]
			if e and ahora > a.fin then
				e.sale = ahora + P.descansa
			end
			a.m:Destroy()
			table.remove(A, i)
		else
			camina(a, dt, fuera)
		end
	end
end

-- las patrullas pisan la ciudad, pero atraviesan personas y vehículos: ni empujan ni salen volando
local function grupos()
	PhysicsService:RegisterCollisionGroup("Patrulla")
	PhysicsService:RegisterCollisionGroup("Movil")
	PhysicsService:CollisionGroupSetCollidable("Patrulla", "Movil", false)
	local function marca(o: Instance)
		if o:IsA("BasePart") then
			o.CollisionGroup = "Movil"
		end
	end
	local function todo(o: Instance)
		o.DescendantAdded:Connect(marca)
		for _, p in o:GetDescendants() do
			marca(p)
		end
	end
	local function persona(j: Player)
		j.CharacterAdded:Connect(todo)
		if j.Character then
			todo(j.Character)
		end
	end
	Players.PlayerAdded:Connect(persona)
	for _, j in Players:GetPlayers() do
		persona(j)
	end
	task.spawn(function()
		local f = Workspace:WaitForChild("Autos", 30)
		if f then
			todo(f)
		end
	end)
end

function Buscado.inicia()
	if casa then
		return
	end
	grupos()
	local f = Instance.new("Folder")
	f.Name = "Patrullas"
	f.Parent = Workspace
	casa = f
	task.spawn(function()
		local antes = os.clock()
		while true do
			task.wait(0.2)
			local h = os.clock()
			local ok, e = pcall(paso, math.min(h - antes, 0.5))
			antes = h
			if not ok then
				warn("Buscado:", e)
			end
		end
	end)
end

return Buscado

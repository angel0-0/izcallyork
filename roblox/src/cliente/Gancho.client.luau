--!strict
-- Moverse a pie y con gancho, del lado de quien juega. Mira hacia el ancla y te jala; mira a otro lado y te balanceas.
-- Los números vienen de la versión de navegador (web/js/movimiento.js) multiplicados por la escala.
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage:WaitForChild("Compartido"):WaitForChild("Config"))
local Remoto = ReplicatedStorage:WaitForChild("Remotos"):WaitForChild("Gancho") :: RemoteEvent

local yo = Players.LocalPlayer
local G, ES = Config.Gancho, Config.E

type Orilla = { y: number, dir: Vector3, t: number, ancla: Vector3 }
type Cuerda = {
	n: number, -- 1 = mano izquierda, 2 = mano derecha
	atributo: string,
	estado: "nada" | "vuela" | "cuelga",
	ancla: Vector3,
	largo: number,
	t: number,
	viaje: number,
	pared: boolean,
	sube: number, -- cuánto más arriba del ancla hay que llegar para librar la orilla del techo
	orilla: Orilla?, -- azotea a la que se va a trepar
	dist: number,
	vu: number, -- velocidad hacia el ancla
	ojo: number, -- qué tanto se mira hacia el ancla
}
local function cuerda(n: number, atributo: string): Cuerda
	return { n = n, atributo = atributo, estado = "nada", ancla = Vector3.zero, largo = 0, t = 0, viaje = 0, pared = false, sube = 1.1 * ES, orilla = nil, dist = 0, vu = 0, ojo = 0 }
end
local ganchos: { Cuerda } = { cuerda(1, "AnclaMia"), cuerda(2, "AnclaMia2") }
local trepa: Orilla? = nil -- la orilla del último gancho que se soltó
local empuje: { v: Vector3, t: number }? = nil -- el rebote aparta de la pared un instante
local carga = G.cargas -- las dos manos gastan de aquí
local niega = -9 -- cuándo se intentó sin carga: el marcador parpadea en rojo
-- Lo que se lleva de vuelo. Sin esto el Humanoid frena en el aire a la velocidad de caminar y se pierde el impulso.
local inercia: Vector3? = nil
local seSolto = -9
-- de trapo: el cuerpo rueda suelto un momento (saltar de un vehículo en marcha)
local trapo: number? = nil

local function partes(): (Humanoid?, BasePart?)
	local c = yo.Character
	local h = c and c:FindFirstChildOfClass("Humanoid")
	local r = c and c:FindFirstChild("HumanoidRootPart")
	return if h and h.Health > 0 then h else nil, if r and r:IsA("BasePart") then r else nil
end

local function libre(): boolean
	for _, g in ganchos do
		if g.estado ~= "nada" then
			return false
		end
	end
	return true
end

local function colgando(): boolean
	for _, g in ganchos do
		if g.estado == "cuelga" then
			return true
		end
	end
	return false
end

local function sinGente(): RaycastParams
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	local fuera = {}
	for _, j in Players:GetPlayers() do
		if j.Character then
			table.insert(fuera, j.Character)
		end
	end
	rp.FilterDescendantsInstances = fuera
	return rp
end

local function mira(): RaycastResult?
	local cam, _, r = Workspace.CurrentCamera, partes()
	if not cam or not r then
		return nil
	end
	local rp = sinGente()
	local alcance = if yo:GetAttribute("CableLargo") then G.alcanceLargo else G.alcance
	local atras = (cam.CFrame.Position - r.Position).Magnitude
	local dir = cam.CFrame.LookVector
	-- si apuntas casi a la orilla de un techo o un poste, ayuda un poco
	for _, d in { Vector3.zero, Vector3.new(0, 0.05, 0), cam.CFrame.RightVector * 0.05, cam.CFrame.RightVector * -0.05, Vector3.new(0, 0.11, 0) } do
		local q = Workspace:Raycast(cam.CFrame.Position + dir * atras * 0.6, (dir + d).Unit * (alcance + atras), rp)
		if q and (q.Position - r.Position).Magnitude < alcance and (q.Position - r.Position).Magnitude > 8 then
			return q
		end
	end
	return nil
end

local function fuera(g: Cuerda, impulso: boolean)
	if g.estado == "nada" then
		return
	end
	local h, r = partes()
	if g.estado == "cuelga" then
		trepa = g.orilla or trepa
	end
	local colgaba = g.estado == "cuelga"
	g.orilla = nil -- si la punta no llegó, no hay de qué treparse
	g.estado = "nada"
	-- mientras la otra mano siga colgada, el cuerpo sigue suelto y el impulso se guarda para el final
	if not colgando() then
		if colgaba and r and impulso then
			local v = r.AssemblyLinearVelocity
			local m = v.Magnitude / ES
			if m > 9 then
				-- soltarse al frente del balanceo empuja más; muy arriba o de regreso, casi nada
				local d = r.Position - g.ancla
				local plano = Vector3.new(v.X, 0, v.Z)
				local frente = if plano.Magnitude > 1 then d:Dot(plano.Unit) / math.max(d.Magnitude, 1) else 0
				local b = math.min(1, g.t / 0.35) * (if frente > -0.2 then 1 else 0.3)
				local k = 1 + b * (3.4 + m * 0.08) * math.max(0, 1 - (m * ES / G.velMax) ^ 2) / m
				v = Vector3.new(v.X * k, math.max(v.Y, 0) * k + math.clamp(3.8 - v.Y / ES * 0.3, 0.6, 3.8) * ES, v.Z * k)
				r.AssemblyLinearVelocity = v
				if g.t > 0.3 then
					carga = math.min(if yo:GetAttribute("CableLargo") then G.cargasLargo else G.cargas, carga + 1)
				end
			end
			inercia, seSolto = Vector3.new(v.X, 0, v.Z), os.clock()
		end
		if h then
			h.PlatformStand = false
			h:ChangeState(Enum.HumanoidStateType.Freefall)
		end
	end
	local c = yo.Character
	if c then
		c:SetAttribute(g.atributo, nil)
	end
	Remoto:FireServer("suelta", g.n)
end

local function lanza(g: Cuerda)
	local h, r = partes()
	if carga < 1 and g.estado == "nada" and yo:GetAttribute("TieneGancho") then
		niega = os.clock()
		return
	end
	if not h or not r or g.estado ~= "nada" or h.SeatPart or not yo:GetAttribute("TieneGancho") or yo:GetAttribute("Noqueado") or yo:GetAttribute("Preso") ~= nil then
		return
	end
	if g.n == 2 and not yo:GetAttribute("DosGanchos") then
		return
	end
	local q = mira()
	if not q then
		return
	end
	local ancla = q.Position
	g.ancla, g.pared = ancla, math.abs(q.Normal.Y) < 0.5
	g.sube, g.orilla, trepa, empuje = 1.1 * ES, nil, nil, nil
	if g.pared then
		local dentro = ancla - Vector3.new(q.Normal.X, 0, q.Normal.Z).Unit * 2
		local rp = RaycastParams.new()
		rp.FilterType = Enum.RaycastFilterType.Exclude
		rp.FilterDescendantsInstances = { h.Parent :: Instance }
		local techo = Workspace:Raycast(dentro + Vector3.new(0, 9 * ES, 0), Vector3.new(0, -9 * ES, 0), rp)
		if techo and techo.Normal.Y > 0.6 then
			g.sube = math.max(g.sube, techo.Position.Y + 1.7 * ES - ancla.Y)
			g.orilla = { y = techo.Position.Y, dir = -Vector3.new(q.Normal.X, 0, q.Normal.Z).Unit, t = 0, ancla = ancla }
		end
	end
	g.largo, g.t = (ancla - r.Position).Magnitude, 0
	g.viaje = g.largo / G.vuela
	g.estado = "vuela"
	carga -= 1
	local c = yo.Character
	if c then
		c:SetAttribute(g.atributo, ancla)
	end
	Remoto:FireServer("lanza", ancla, g.n)
end

local function boton(g: Cuerda, accion: string, titulo: string, lugar: UDim2, ...: Enum.KeyCode)
	ContextActionService:BindAction(accion, function(_, s)
		if s == Enum.UserInputState.Begin then
			lanza(g)
		elseif s == Enum.UserInputState.End or s == Enum.UserInputState.Cancel then
			fuera(g, true)
		end
		return Enum.ContextActionResult.Sink
	end, true, ...)
	ContextActionService:SetTitle(accion, titulo)
	ContextActionService:SetPosition(accion, lugar)
end
boton(ganchos[1], "Gancho", "Gancho", UDim2.new(1, -170, 1, -170), Enum.KeyCode.E, Enum.KeyCode.ButtonR1)

-- el de la otra mano solo aparece cuando ya es suyo. Los avisos de cercanía van en F
local hayDos = false
local function segundo()
	local si = yo:GetAttribute("DosGanchos") == true
	if si == hayDos then
		return
	end
	hayDos = si
	if si then
		boton(ganchos[2], "Gancho2", "Gancho 2", UDim2.new(1, -170, 1, -240), Enum.KeyCode.R, Enum.KeyCode.ButtonL2)
	else
		fuera(ganchos[2], false)
		ContextActionService:UnbindAction("Gancho2")
	end
end
yo:GetAttributeChangedSignal("DosGanchos"):Connect(segundo)
segundo()

ContextActionService:BindAction("Correr", function(_, s)
	local h = partes()
	if h then
		h.WalkSpeed = if s == Enum.UserInputState.Begin then Config.Corre else Config.Camina
	end
	return Enum.ContextActionResult.Pass
end, true, Enum.KeyCode.LeftShift, Enum.KeyCode.ButtonL3)
ContextActionService:SetTitle("Correr", "Correr")
ContextActionService:SetPosition("Correr", UDim2.new(1, -240, 1, -100))

-- sin número, el servidor suelta las dos manos
Remoto.OnClientEvent:Connect(function(que, n)
	if que == "suelta" then
		for _, g in ganchos do
			if n == nil or n == g.n then
				fuera(g, false)
			end
		end
	end
end)

-- ---------- rodar y barrerse ----------
local RUEDA = {
	dura = 0.5,
	barre = 1.2, -- lo más que dura la barrida si no se suelta la tecla
	espera = 0.9,
	vel = 8.6 * ES,
	tope = Config.VelMaxPie, -- la vigilancia del servidor aguanta 1.25 veces esto
	corriendo = (Config.Camina + Config.Corre) / 2,
	alto = math.sqrt(2 * Config.Gravedad * 3.8 * ES), -- con qué velocidad se llega al piso desde 3.8 m
}
type Rueda = { barre: boolean, t: number, dir: Vector3, vel: number, conserva: boolean }
local rueda: Rueda? = nil
local espera, pide, teclaX = 0, 0, false
-- lo último que se supo del vuelo, para que el piso no se coma la velocidad al caer
local volaba, vuelo, baja, cayo = false, 0, 0, -9

-- Las posturas se ponen sobre la animación, junta por junta. Sirve con Motor6D y con AnimationConstraint
local juntas: { [string]: any }? = nil
local function buscaJuntas(c: Model)
	local js: { [string]: any } = {}
	for _, o in c:GetDescendants() do
		if o:IsA("Motor6D") or o.ClassName == "AnimationConstraint" then
			js[o.Name] = o
		end
	end
	juntas = js
end

local function tuerce(nombre: string, ang: number)
	local m = juntas and juntas[nombre]
	if m then
		m.Transform = CFrame.Angles(ang, 0, 0)
	end
end

local function postura(cuerpo: CFrame, lomo: number, brazo: number, muslo: number, rodilla: number)
	local js = juntas
	local m = js and (js.Root or js.RootJoint)
	if not m then
		return
	end
	local base = if m:IsA("Motor6D") then m.C0 elseif m.Attachment0 then m.Attachment0.CFrame else CFrame.identity
	m.Transform = base:Inverse() * cuerpo * base
	tuerce("Waist", lomo)
	for _, lado in { "Left", "Right" } do
		tuerce(lado .. "Shoulder", brazo)
		tuerce(lado .. "Hip", muslo)
		tuerce(lado .. "Knee", rodilla)
	end
end

local function termina()
	if rueda then
		rueda = nil
		espera = RUEDA.espera
		postura(CFrame.identity, 0, 0, 0, 0) -- la animación normal vuelve a mandar en el siguiente cuadro
	end
end

local function empieza(h: Humanoid, r: BasePart)
	if rueda or espera > 0 or h.SeatPart or h.PlatformStand or colgando() then
		return
	end
	local v, m = r.AssemblyLinearVelocity, h.MoveDirection
	local plano = Vector3.new(v.X, 0, v.Z)
	local rapido, alto = plano.Magnitude, false
	if os.clock() - cayo < 0.25 then
		rapido = math.max(rapido, vuelo)
		alto = baja > RUEDA.alto
	end
	local mirando = r.CFrame.LookVector * Vector3.new(1, 0, 1)
	local dir = if m.Magnitude > 0.1 then m.Unit elseif plano.Magnitude > 3 then plano.Unit elseif mirando.Magnitude > 0.01 then mirando.Unit else Vector3.new(0, 0, -1)
	if rapido > RUEDA.corriendo and not alto then
		local vel = math.max(rapido, math.min(Config.Corre * 1.12 + 2.6 * ES, rapido + 3 * ES))
		rueda = { barre = true, t = 0, dir = dir, vel = math.min(vel, RUEDA.tope), conserva = false }
	else
		rueda = { barre = false, t = 0, dir = dir, vel = math.clamp(rapido, RUEDA.vel, RUEDA.tope), conserva = alto }
	end
	-- con vuelo del gancho la barrida conserva la velocidad que traía
	if rueda and os.clock() - seSolto < 6 then
		rueda.vel = math.clamp(rapido, rueda.vel, 34 * ES)
	end
	pide, inercia = 0, nil
	buscaJuntas(h.Parent :: Model)
end

ContextActionService:BindAction("Rueda", function(_, s)
	teclaX = s == Enum.UserInputState.Begin
	if teclaX then
		local h, r = partes()
		if h and r then
			if h.FloorMaterial == Enum.Material.Air then
				pide = 0.45 -- en el aire se apunta para cuando toque el piso
			else
				empieza(h, r)
			end
		end
	end
	return Enum.ContextActionResult.Sink
end, true, Enum.KeyCode.Q, Enum.KeyCode.X, Enum.KeyCode.ButtonL1)
ContextActionService:SetTitle("Rueda", "Rueda")
-- en tableta el botón de saltar de Roblox es más grande: los demás se recorren
local function acomoda()
	local cam = Workspace.CurrentCamera
	local s = if cam then cam.ViewportSize else Vector2.zero
	local k = if math.min(s.X, s.Y) > 500 then 80 else 0
	ContextActionService:SetPosition("Gancho", UDim2.new(1, -170 - k, 1, -170))
	ContextActionService:SetPosition("Rueda", UDim2.new(1, -170 - k, 1, -100))
	ContextActionService:SetPosition("Correr", UDim2.new(1, -240 - k, 1, -100))
	if hayDos then
		ContextActionService:SetPosition("Gancho2", UDim2.new(1, -170 - k, 1, -240))
	end
end
acomoda()
if Workspace.CurrentCamera then
	Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(acomoda)
end
yo:GetAttributeChangedSignal("DosGanchos"):Connect(function()
	task.defer(acomoda)
end)

local function rodando(q: Rueda, dt: number, h: Humanoid, r: BasePart)
	q.t += dt
	local v, st = r.AssemblyLinearVelocity, h:GetState()
	local plano = Vector3.new(v.X, 0, v.Z).Magnitude
	local vuela = h.FloorMaterial == Enum.Material.Air or st == Enum.HumanoidStateType.Freefall or st == Enum.HumanoidStateType.Jumping
	-- se acaba al saltar, al quedarse sin piso, al chocar o al subirse a algo
	if h.Jump or h.SeatPart or (q.t > 0.1 and (vuela or plano < q.vel * 0.25)) then
		return termina()
	end
	local vel = q.vel
	if q.barre then
		q.vel -= (2.3 * ES + q.vel * 0.05) * dt
		vel = q.vel
		if vel < Config.Camina or q.t > RUEDA.barre or (not teclaX and q.t > 0.4) then
			return termina()
		end
		local m = h.MoveDirection
		if m.Magnitude > 0.1 then
			-- barriéndose solo se puede corregir un poco el rumbo
			local ang = math.atan2(q.dir:Cross(m.Unit).Y, q.dir:Dot(m.Unit))
			q.dir = CFrame.Angles(0, math.clamp(ang, -1.5 * dt, 1.5 * dt), 0) * q.dir
		end
	else
		local k = q.t / RUEDA.dura
		if k >= 1 then
			return termina()
		end
		if not q.conserva then
			vel *= 1 - 0.35 * k
		end
	end
	r.AssemblyLinearVelocity = Vector3.new(q.dir.X * vel, v.Y, q.dir.Z * vel)
	-- con cuerpo de seis piezas no hay rodillas que doblar: solo gira o se acuesta el tronco
	local dobla = juntas ~= nil and juntas.RightKnee ~= nil
	if q.barre then
		local w = math.min(1, q.t / 0.12)
		postura(CFrame.new(0, -1.3 * w, 0) * CFrame.Angles((if dobla then 0.55 else 0.9) * w, 0, 0), 0.1 * w, -0.7 * w, 1 * w, -0.25 * w)
	else
		local k = q.t / RUEDA.dura
		local w = math.min(1, math.sin(k * math.pi) * 2)
		postura(CFrame.new(0, if dobla then -0.5 * w else 0, 0) * CFrame.Angles(-2 * math.pi * k, 0, 0), -1.15 * w, 1.5 * w, 2 * w, -2.2 * w)
	end
end

-- la cobija: mantener el salto mientras se cae la abre y se planea. No hace falta comprarla
local cobija: Model? = nil
local cayendo = 0
local function tela(c: Model, si: boolean)
	if si == (cobija ~= nil) then
		return
	end
	if cobija then
		cobija:Destroy()
		cobija = nil
		return
	end
	local r = c:FindFirstChild("HumanoidRootPart")
	if not r or not r:IsA("BasePart") then
		return
	end
	local m = Instance.new("Model")
	m.Name = "Cobija"
	local COL = { "e2442f", "f7c531", "f6ecd2", "1fae9a", "2b86c5", "1fae9a", "f6ecd2", "f7c531", "e2442f" }
	for i, h in COL do
		-- franjas de sarape que forman una vela curva sobre la cabeza
		local k = (i - 5) / 4
		local p = Instance.new("Part")
		p.Size, p.Color, p.Material = Vector3.new(1.15, 0.14, 5.4), Color3.fromHex(h), Enum.Material.Fabric
		p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = false, false, false, true
		p.CFrame = r.CFrame * CFrame.new(k * 4.3, 4.6 - k * k * 1.7, 0) * CFrame.Angles(0, 0, -k * 0.72)
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1, w.Parent = r, p, p
		p.Parent = m
	end
	m.Parent = c
	cobija = m
end
local function planea(dt: number, h: Humanoid, r: BasePart): boolean
	local v = r.AssemblyLinearVelocity
	local baja = h.FloorMaterial == Enum.Material.Air and v.Y < 0
	cayendo = if baja then cayendo + dt else 0
	local aprieta = h.Jump or UserInputService:IsKeyDown(Enum.KeyCode.Space) or UserInputService:IsGamepadButtonDown(Enum.UserInputType.Gamepad1, Enum.KeyCode.ButtonA)
	-- solo si de verdad viene cayendo: un brinco normal no la abre
	local si = baja and aprieta and (cobija ~= nil or (cayendo > 0.45 and v.Y < -9 * ES))
	tela(h.Parent :: Model, si)
	if not si then
		return false
	end
	local cam = Workspace.CurrentCamera
	local mira = if h.MoveDirection.Magnitude > 0.1 then h.MoveDirection.Unit elseif cam then (cam.CFrame.LookVector * Vector3.new(1, 0, 1)).Unit else r.CFrame.LookVector
	local real = Vector3.new(v.X, 0, v.Z)
	-- el Humanoid frena en el aire cuadro por cuadro: se parte de lo guardado, salvo que haya pegado con algo
	local plano = inercia or real
	if plano.Magnitude > 6 * ES and real.Magnitude < plano.Magnitude * 0.3 and cayendo > 0.8 then
		plano = real
	end
	plano += (mira * math.max(13 * ES, plano.Magnitude * 0.97) - plano) * math.min(1, dt * 1.6)
	r.AssemblyLinearVelocity = Vector3.new(plano.X, v.Y + (-5.5 * ES - v.Y) * math.min(1, dt * 3.5) + Workspace.Gravity * dt, plano.Z)
	inercia, seSolto = plano, os.clock()
	return true
end

-- lo de ir a pie, mientras no se cuelga de nada
local function aPie(dt: number, h: Humanoid, r: BasePart)
	if not h.SeatPart and planea(dt, h, r) then
		volaba, vuelo, baja = true, 0, 0
		return
	end
	local v = r.AssemblyLinearVelocity
	local plano = Vector3.new(v.X, 0, v.Z).Magnitude
	if h.FloorMaterial == Enum.Material.Air then
		-- el último cuadro antes de tocar ya viene frenado: se guarda lo de un instante antes
		vuelo = if volaba then math.max(plano, vuelo - 120 * dt) else plano
		baja = if volaba then math.max(-v.Y, baja - 200 * dt) else -v.Y
		volaba = true
	else
		empuje = nil
		if volaba then
			volaba, cayo = false, os.clock()
			if pide > 0 or teclaX then
				empieza(h, r)
			end
		end
		-- al caer corriendo la velocidad se va perdiendo, no de golpe
		local i = inercia
		if i then
			i *= math.exp(-3.4 * dt)
			inercia = if i.Magnitude > Config.Corre and not rueda then i else nil
			if inercia then
				r.AssemblyLinearVelocity = Vector3.new(i.X, v.Y, i.Z)
			end
		end
	end
	local i = inercia
	if i and h.FloorMaterial == Enum.Material.Air and not empuje then
		if plano < i.Magnitude * 0.45 then
			i = Vector3.new(v.X, 0, v.Z) -- pegó con algo
		end
		-- en el aire se corrige el rumbo sin perder lo que se trae
		local m = h.MoveDirection
		if m.Magnitude > 0.1 then
			local antes = i.Magnitude
			i += m.Unit * 15 * ES * dt
			if i.Magnitude > math.max(antes, Config.Corre) then
				i = i.Unit * math.max(antes, Config.Corre)
			end
		end
		i *= 1 - 0.03 * dt
		inercia = i
		r.AssemblyLinearVelocity = Vector3.new(i.X, v.Y, i.Z)
	end
	local q, e = rueda, empuje
	if q then
		rodando(q, dt, h, r)
	elseif e then
		e.t -= dt
		if e.t <= 0 then
			empuje = nil
		else
			r.AssemblyLinearVelocity = Vector3.new(e.v.X, v.Y, e.v.Z)
		end
	end
end

-- ---------- un paso ----------
-- pegado a la orilla del techo: termina de subir y entra, en vez de resbalarse por la pared
local function trepando(o: Orilla, dt: number, h: Humanoid, r: BasePart)
	o.t += dt
	local pies = r.Position.Y - 3
	local cerca = Vector3.new(o.ancla.X - r.Position.X, 0, o.ancla.Z - r.Position.Z).Magnitude < 4 * ES
	if o.t > 1.6 or not cerca or o.y - pies > 5 * ES then
		trepa = nil
	else
		local v = r.AssemblyLinearVelocity
		if pies < o.y + 0.5 then
			r.AssemblyLinearVelocity = Vector3.new(v.X, math.max(v.Y, math.sqrt(2 * Workspace.Gravity * (o.y - pies + 2.5))), v.Z)
		else
			r.AssemblyLinearVelocity = Vector3.new(o.dir.X * 5 * ES, v.Y, o.dir.Z * 5 * ES)
			if o.t > 0.25 and h.FloorMaterial ~= Enum.Material.Air then
				trepa = nil
			end
		end
	end
end

local function hacia(g: Cuerda, r: BasePart): Vector3
	return g.ancla + Vector3.new(0, g.sube, 0) - r.Position
end

-- lo que un cable le hace a la velocidad en este paso. parte: cuánto jala cada uno cuando son dos
local function jalon(g: Cuerda, v: Vector3, look: Vector3?, parte: number, dt: number, r: BasePart): Vector3
	local d = hacia(g, r)
	local dist, u = d.Magnitude, d.Unit
	local ve = look or u
	local ojo = ve:Dot(u)
	local jala = if ojo > 0.82 then 1 elseif ojo > 0.3 then 0.45 + (ojo - 0.3) * 1.05 else 0.26
	if g.pared and ojo < 0.82 then
		-- balanceo: el impulso sigue el arco hacia donde miras
		local tan = ve - u * ve:Dot(u)
		if tan.Magnitude > 0.05 then
			v += tan.Unit * G.balanceo * parte * math.clamp(1.2 - v.Magnitude / (25 * ES), 0, 1) * dt
		end
		jala = 0.12
	end
	local vu = v:Dot(u)
	v += u * G.jala * jala * parte * math.clamp(1.25 - vu / G.tope, 0, 1) * dt
	g.largo = math.min(g.largo, dist) - (if jala > 0.4 then 3 else 1) * ES * dt * (if g.pared and jala < 0.2 then 0.3 else 1)
	vu = v:Dot(u)
	if dist > g.largo and vu < 0 then
		v -= u * vu * math.min(1, dt * 25)
	end
	-- al llegar a la orilla de un techo, justo el empujón que falta para caer arriba
	local dh, vh = Vector3.new(d.X, 0, d.Z).Magnitude, Vector3.new(v.X, 0, v.Z).Magnitude
	if g.sube > 1.2 * ES and dh < math.max(9 * ES, vh * 0.8) and d.Y > 0.3 and v:Dot(u) > 6 * ES then
		local quiero = math.min(d.Y / math.max(dh / math.max(6 * ES, vh), 0.12), 17 * ES)
		if v.Y < quiero then
			v += Vector3.new(0, (quiero - v.Y) * math.min(1, dt * 9), 0)
		end
	end
	g.dist, g.vu, g.ojo = dist, vu, ojo
	return v
end

RunService.PreSimulation:Connect(function(dt)
	espera, pide = math.max(0, espera - dt), math.max(0, pide - dt)
	local h, r = partes()
	local rueda3 = trapo
	if rueda3 and h and r then
		-- suelto: rebota y se arrastra hasta que pierde velocidad
		if os.clock() > rueda3 or (r.AssemblyLinearVelocity.Magnitude < 9 and os.clock() > rueda3 - 2.2) or h.SeatPart then
			trapo = nil
			h.PlatformStand = false
			h:ChangeState(Enum.HumanoidStateType.GettingUp)
		else
			h.PlatformStand = true
			return
		end
	end
	if not h or not r then
		for _, g in ganchos do
			g.estado = "nada"
		end
		termina()
		return
	end
	local tope = if yo:GetAttribute("CableLargo") then G.cargasLargo else G.cargas
	local cuelgan: { Cuerda } = {}
	for _, g in ganchos do
		if g.estado == "cuelga" then
			table.insert(cuelgan, g)
		end
	end
	if #cuelgan == 0 then
		carga = math.min(tope, carga + dt * (if h.FloorMaterial ~= Enum.Material.Air then G.recargaPiso else G.recargaAire))
	end
	yo:SetAttribute("Cargas", math.floor(carga))
	yo:SetAttribute("CargaFina", math.floor(carga * 10) / 10)
	if #cuelgan == 0 then
		local o = trepa
		if not o then
			aPie(dt, h, r)
		elseif libre() then
			trepando(o, dt, h, r)
		end
	end
	-- las puntas que van en camino; la que llega empieza a jalar en el siguiente paso
	for _, g in ganchos do
		if g.estado == "vuela" then
			g.t += dt
			if g.t >= g.viaje then
				termina()
				volaba, inercia, trapo = false, nil, nil
				tela(h.Parent :: Model, false)
				local d = hacia(g, r)
				g.estado, g.t = "cuelga", 0
				h.PlatformStand = true
				r.AssemblyLinearVelocity += d.Unit * 5.5 * ES + Vector3.new(0, 2.4 * ES, 0)
				g.largo = d.Magnitude
			end
		end
	end
	if #cuelgan == 0 then
		return
	end
	local cam = Workspace.CurrentCamera
	local look = if cam then cam.CFrame.LookVector else nil
	-- la gravedad del mundo es más fuerte: aquí se compensa (una sola vez, aunque sean dos cables) para que el vuelo se sienta suave
	local v = r.AssemblyLinearVelocity + Vector3.new(0, (Workspace.Gravity - G.gravedadColgado) * dt, 0)
	local parte = if #cuelgan > 1 then 0.72 else 1
	for _, g in cuelgan do
		g.t += dt
		v = jalon(g, v, look, parte, dt, r)
	end
	if v.Magnitude > G.velMax then
		v = v.Unit * G.velMax
	end
	-- a media pared, sin orilla que trepar: se queda colgando hasta que suelte la tecla
	for _, g in cuelgan do
		if g.dist < 3.2 * ES and not g.orilla then
			v *= math.exp(-7 * dt)
			v += Vector3.new(0, G.gravedadColgado * dt, 0) + hacia(g, r) * dt * 2
		end
	end
	r.AssemblyLinearVelocity = v
	-- el cuerpo gira hacia donde va
	local plano = Vector3.new(v.X, 0, v.Z)
	if plano.Magnitude > 3 then
		local quiere = CFrame.lookAt(Vector3.zero, plano.Unit)
		local giro = (r.CFrame.Rotation:Inverse() * quiere)
		local eje, ang = giro:ToAxisAngle()
		r.AssemblyAngularVelocity = r.CFrame.Rotation * (eje * math.clamp(ang, -1.5, 1.5) * 8)
	end
	for _, g in cuelgan do
		if g.dist < 2.6 * ES and g.orilla then
			fuera(g, true)
		end
	end
	-- saltar suelta las dos manos, con un solo impulso
	if h.Jump and colgando() then
		for _, g in cuelgan do
			fuera(g, true)
		end
		r.AssemblyLinearVelocity += Vector3.new(0, 2.4 * ES, 0)
	end
end)

-- ---------- rebote en pared y doble salto ----------
-- El doble salto es uno por vuelo: se vuelve a tener al tocar el piso o al engancharse. Pide un momento en el aire para no gastarse con el primer salto
local aire, usado, solto = 0, false, false -- solto: ya dejó de apretar el salto anterior
local rebotes = 0 -- seguidos, sin tocar el piso
RunService.Heartbeat:Connect(function(dt)
	local h = partes()
	if h and h.FloorMaterial == Enum.Material.Air and libre() then
		aire += dt
		solto = solto or not h.Jump
	else
		aire, usado, solto = 0, false, false
		-- colgado, FloorMaterial puede quedarse con el piso de antes: solo cuenta estando suelto
		if h and libre() then
			rebotes = 0
		end
	end
end)

-- hacia dónde apunta la pared más cercana, si hay una pegada al cuerpo
local function paredCerca(r: BasePart): Vector3?
	local rp = sinGente()
	rp.RespectCanCollide = true
	local mejor, normal = math.huge, nil :: Vector3?
	for i = 0, 7 do
		local a = i * math.pi / 4
		local q = Workspace:Raycast(r.Position, r.CFrame.Rotation * Vector3.new(math.sin(a), 0, -math.cos(a)) * 2.6, rp)
		if q and math.abs(q.Normal.Y) < 0.35 and q.Distance < mejor then
			mejor, normal = q.Distance, (q.Normal * Vector3.new(1, 0, 1)).Unit
		end
	end
	return normal
end

local function rebota(): boolean
	local h, r = partes()
	if not h or not r or not solto or aire < 0.22 or rebotes >= 3 or trepa or not libre() or h.SeatPart then
		return false
	end
	local n = paredCerca(r)
	if not n then
		return false
	end
	rebotes += 1
	-- hay que volver a soltar el salto para el siguiente rebote o para el doble salto, que sigue sin gastarse
	aire, solto = 0, false
	local v = r.AssemblyLinearVelocity
	local plano = Vector3.new(v.X, 0, v.Z)
	local sale = (plano - n * plano:Dot(n)) * 0.95 + n * 6.6 * ES + h.MoveDirection * 1.4 * ES
	local tope = math.max(Config.VelMaxPie, plano.Magnitude)
	if sale.Magnitude > tope then
		sale = sale.Unit * tope
	end
	r.AssemblyLinearVelocity = Vector3.new(sale.X, math.max(v.Y, math.sqrt(2 * Workspace.Gravity * 1.65 * ES)), sale.Z)
	empuje = { v = sale, t = 0.18 }
	h:ChangeState(Enum.HumanoidStateType.Freefall)
	return true
end

local function dobla()
	local h, r = partes()
	if not h or not r or usado or not solto or aire < 0.22 or not libre() or h.SeatPart or not yo:GetAttribute("DobleSalto") then
		return
	end
	usado = true
	local v, d = r.AssemblyLinearVelocity, h.MoveDirection
	local plano = Vector3.new(v.X, 0, v.Z)
	if d.Magnitude > 0.1 then
		-- permite cambiar de rumbo en el aire
		plano = plano * 0.35 + d.Unit * math.max(plano.Magnitude * 0.9, Config.Camina) * 0.65
	end
	r.AssemblyLinearVelocity = Vector3.new(plano.X, math.max(v.Y, math.sqrt(2 * Workspace.Gravity * Config.DobleSalto)), plano.Z)
	h:ChangeState(Enum.HumanoidStateType.Freefall)
end
UserInputService.JumpRequest:Connect(function()
	if not rebota() then
		dobla()
	end
end)

yo.CharacterAdded:Connect(function()
	for _, g in ganchos do
		g.estado, g.orilla = "nada", nil
	end
	carga, trepa, empuje, rueda, juntas = G.cargas, nil, nil, nil, nil
	inercia, trapo, cobija, cayendo = nil, nil, nil, 0
	espera, pide, volaba, rebotes = 0, 0, false, 0
end)

-- ---------- lo que avienta: chihuahuas y saltar de un vehículo ----------
-- cliente/Armas pone "Empuje" después de cambiar la velocidad: aquí se guarda para que el vuelo no se frene
yo:GetAttributeChangedSignal("Empuje"):Connect(function()
	local v = yo:GetAttribute("Empuje")
	if typeof(v) == "Vector3" then
		inercia, seSolto, rueda = Vector3.new(v.X, 0, v.Z), os.clock(), nil
	end
end)
local function vigilaAsiento(c: Model)
	local h = c:WaitForChild("Humanoid", 10)
	if not h or not h:IsA("Humanoid") then
		return
	end
	local antes = Vector3.zero
	RunService.Heartbeat:Connect(function()
		if h.SeatPart then
			antes = h.SeatPart.AssemblyLinearVelocity
		end
	end)
	h.Seated:Connect(function(si)
		if si or yo:GetAttribute("Preso") ~= nil then
			return
		end
		local r = c:FindFirstChild("HumanoidRootPart")
		local v = antes
		antes = Vector3.zero
		if not r or not r:IsA("BasePart") or v.Magnitude < 8 * ES then
			return
		end
		task.wait() -- que termine de soltarse del asiento
		local lado = v.Unit:Cross(Vector3.yAxis)
		r.AssemblyLinearVelocity = v * 0.9 + Vector3.new(0, 5 * ES, 0) - lado * 2 * ES
		r.AssemblyAngularVelocity = -lado * math.clamp(v.Magnitude / ES * 0.5, 6, 16) + Vector3.new(0, math.random() * 6 - 3, 0)
		trapo = os.clock() + math.clamp(v.Magnitude / ES * 0.12, 1.6, 3.2) + 1
	end)
end
yo.CharacterAdded:Connect(vigilaAsiento)
if yo.Character then
	task.spawn(vigilaAsiento, yo.Character)
end

-- ---------- mira y cargas ----------
local TINTA, AMA, ROJO, PAPEL = Color3.fromHex("1b1620"), Color3.fromHex("f7c531"), Color3.fromHex("e2442f"), Color3.fromHex("f6ecd2")
local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.DisplayOrder, gui.IgnoreGuiInset = "Mira", false, -2, true
gui.Parent = yo:WaitForChild("PlayerGui")
local function marco(padre: Instance, tam: UDim2, pos: UDim2, color: Color3, redondo: number, filo: number): Frame
	local f = Instance.new("Frame")
	f.AnchorPoint, f.Size, f.Position, f.BackgroundColor3, f.BorderSizePixel = Vector2.new(0.5, 0.5), tam, pos, color, 0
	local e = Instance.new("UICorner")
	e.CornerRadius, e.Parent = UDim.new(redondo, 0), f
	if filo > 0 then
		local u = Instance.new("UIStroke")
		u.Thickness, u.Color, u.Parent = filo, TINTA, f
	end
	f.Parent = padre
	return f
end
local centro = marco(gui, UDim2.fromOffset(6, 6), UDim2.fromScale(0.5, 0.5), PAPEL, 1, 2)
local cargas: { { caja: Frame, lleno: Frame } } = {}
for i = 1, G.cargasLargo do
	local caja = marco(gui, UDim2.fromOffset(9, 22), UDim2.new(0.5, 22 + (i - 1) * 16, 0.5, 0), Color3.fromHex("6d6675"), 0.5, 2.5)
	caja.ClipsDescendants = false
	local lleno = Instance.new("Frame")
	lleno.AnchorPoint, lleno.Position, lleno.BorderSizePixel = Vector2.new(0, 1), UDim2.fromScale(0, 1), 0
	lleno.BackgroundColor3 = AMA
	local e = Instance.new("UICorner")
	e.CornerRadius, e.Parent = UDim.new(0.5, 0), lleno
	lleno.Parent = caja
	cargas[i] = { caja = caja, lleno = lleno }
end
local rato = 0
RunService.Heartbeat:Connect(function(dt)
	local h = partes()
	local si = h ~= nil and h.SeatPart == nil and yo:GetAttribute("TieneGancho") == true and yo:GetAttribute("Preso") == nil
	gui.Enabled = si
	-- la cámara se recorre al hombro para que el cuerpo no tape la mira
	local r = h and (h.Parent :: Instance):FindFirstChild("HumanoidRootPart")
	local cam = Workspace.CurrentCamera
	if h and r and r:IsA("BasePart") and cam then
		h.CameraOffset = if si then r.CFrame:VectorToObjectSpace(cam.CFrame.RightVector * 2.1 + Vector3.new(0, 0.7, 0)) else Vector3.zero
	end
	if not si then
		return
	end
	local tope = if yo:GetAttribute("CableLargo") then G.cargasLargo else G.cargas
	local mal = os.clock() - niega < 0.35
	for i, q in cargas do
		local k = math.clamp(carga - i + 1, 0, 1)
		q.caja.Visible = i <= tope
		q.lleno.Size = UDim2.fromScale(1, k)
		q.lleno.BackgroundTransparency = if k >= 1 then 0 else 0.45
		q.caja.BackgroundColor3 = if mal then ROJO else Color3.fromHex("6d6675")
	end
	rato += dt
	if rato > 0.1 then
		rato = 0
		-- amarilla cuando hay de dónde engancharse
		centro.BackgroundColor3 = if carga >= 1 and mira() then AMA else PAPEL
	end
end)

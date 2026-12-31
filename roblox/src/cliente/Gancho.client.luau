--!strict
-- El gancho, del lado de quien juega. Mira hacia el ancla y te jala; mira a otro lado y te balanceas.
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
local estado: "nada" | "vuela" | "cuelga" = "nada"
local ancla, largo, t, viaje = Vector3.zero, 0, 0, 0
local pared = false
local orilla: { y: number, dir: Vector3, t: number }? = nil -- azotea a la que se va a trepar
local sube = 1.1 * ES -- cuánto más arriba del ancla hay que llegar para librar la orilla del techo
local carga = G.cargas

local function partes(): (Humanoid?, BasePart?)
	local c = yo.Character
	local h = c and c:FindFirstChildOfClass("Humanoid")
	local r = c and c:FindFirstChild("HumanoidRootPart")
	return if h and h.Health > 0 then h else nil, if r and r:IsA("BasePart") then r else nil
end

local function mira(): RaycastResult?
	local cam, _, r = Workspace.CurrentCamera, partes()
	if not cam or not r then
		return nil
	end
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	local fuera = {}
	for _, j in Players:GetPlayers() do
		if j.Character then
			table.insert(fuera, j.Character)
		end
	end
	rp.FilterDescendantsInstances = fuera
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

local function fuera(impulso: boolean)
	if estado == "nada" then
		return
	end
	local h, r = partes()
	if estado == "cuelga" and r and impulso then
		local v = r.AssemblyLinearVelocity
		if v.Magnitude > 9 * ES then
			r.AssemblyLinearVelocity = v * 1.05 + Vector3.new(0, 2.8 * ES, 0)
		end
	end
	if estado == "vuela" then
		orilla = nil -- la punta no llegó: no hay de qué treparse
	end
	estado = "nada"
	if h then
		h.PlatformStand = false
		h:ChangeState(Enum.HumanoidStateType.Freefall)
	end
	local c = yo.Character
	if c then
		c:SetAttribute("AnclaMia", nil)
	end
	Remoto:FireServer("suelta")
end

local function lanza()
	local h, r = partes()
	if not h or not r or estado ~= "nada" or h.SeatPart or carga < 1 or not yo:GetAttribute("TieneGancho") then
		return
	end
	local q = mira()
	if not q then
		return
	end
	ancla, pared = q.Position, math.abs(q.Normal.Y) < 0.5
	sube, orilla = 1.1 * ES, nil
	if pared then
		local dentro = ancla - Vector3.new(q.Normal.X, 0, q.Normal.Z).Unit * 2
		local rp = RaycastParams.new()
		rp.FilterType = Enum.RaycastFilterType.Exclude
		rp.FilterDescendantsInstances = { h.Parent :: Instance }
		local techo = Workspace:Raycast(dentro + Vector3.new(0, 9 * ES, 0), Vector3.new(0, -9 * ES, 0), rp)
		if techo and techo.Normal.Y > 0.6 then
			sube = math.max(sube, techo.Position.Y + 1.7 * ES - ancla.Y)
			orilla = { y = techo.Position.Y, dir = -Vector3.new(q.Normal.X, 0, q.Normal.Z).Unit, t = 0 }
		end
	end
	largo, t = (ancla - r.Position).Magnitude, 0
	viaje = largo / G.vuela
	estado = "vuela"
	carga -= 1
	local c = yo.Character
	if c then
		c:SetAttribute("AnclaMia", ancla)
	end
	Remoto:FireServer("lanza", ancla)
end

ContextActionService:BindAction("Gancho", function(_, s)
	if s == Enum.UserInputState.Begin then
		lanza()
	elseif s == Enum.UserInputState.End or s == Enum.UserInputState.Cancel then
		fuera(true)
	end
	return Enum.ContextActionResult.Sink
end, true, Enum.KeyCode.Q, Enum.KeyCode.ButtonL1)
ContextActionService:SetTitle("Gancho", "Gancho")
ContextActionService:SetPosition("Gancho", UDim2.new(1, -170, 1, -170))

ContextActionService:BindAction("Correr", function(_, s)
	local h = partes()
	if h then
		h.WalkSpeed = if s == Enum.UserInputState.Begin then Config.Corre else Config.Camina
	end
	return Enum.ContextActionResult.Pass
end, true, Enum.KeyCode.LeftShift, Enum.KeyCode.ButtonL3)
ContextActionService:SetTitle("Correr", "Correr")
ContextActionService:SetPosition("Correr", UDim2.new(1, -240, 1, -100))

Remoto.OnClientEvent:Connect(function(que)
	if que == "suelta" then
		fuera(false)
	end
end)

RunService.PreSimulation:Connect(function(dt)
	local h, r = partes()
	if not h or not r then
		estado = "nada"
		return
	end
	local tope = if yo:GetAttribute("CableLargo") then G.cargasLargo else G.cargas
	if estado ~= "cuelga" then
		carga = math.min(tope, carga + dt * (if h.FloorMaterial ~= Enum.Material.Air then G.recargaPiso else G.recargaAire))
	end
	yo:SetAttribute("Cargas", math.floor(carga))
	if estado == "nada" then
		-- pegado a la orilla del techo: termina de subir y entra, en vez de resbalarse por la pared
		local o = orilla
		if o then
			o.t += dt
			local pies = r.Position.Y - 3
			local cerca = Vector3.new(ancla.X - r.Position.X, 0, ancla.Z - r.Position.Z).Magnitude < 4 * ES
			if o.t > 1.6 or not cerca or o.y - pies > 5 * ES then
				orilla = nil
			else
				local v = r.AssemblyLinearVelocity
				if pies < o.y + 0.5 then
					r.AssemblyLinearVelocity = Vector3.new(v.X, math.max(v.Y, math.sqrt(2 * Workspace.Gravity * (o.y - pies + 2.5))), v.Z)
				else
					r.AssemblyLinearVelocity = Vector3.new(o.dir.X * 5 * ES, v.Y, o.dir.Z * 5 * ES)
					if o.t > 0.25 and h.FloorMaterial ~= Enum.Material.Air then
						orilla = nil
					end
				end
			end
		end
		return
	end
	t += dt
	local d = ancla + Vector3.new(0, sube, 0) - r.Position
	local dist = d.Magnitude
	if estado == "vuela" then
		if t < viaje then
			return
		end
		estado, t = "cuelga", 0
		h.PlatformStand = true
		local v = r.AssemblyLinearVelocity
		r.AssemblyLinearVelocity = v + d.Unit * 5.5 * ES + Vector3.new(0, 2.4 * ES, 0)
		largo = dist
		return
	end
	local u = d.Unit
	local cam = Workspace.CurrentCamera
	local look = if cam then cam.CFrame.LookVector else u
	local v = r.AssemblyLinearVelocity
	local ojo = look:Dot(u)
	-- la gravedad del mundo es más fuerte: aquí se compensa para que el vuelo se sienta suave
	v += Vector3.new(0, (Workspace.Gravity - G.gravedadColgado) * dt, 0)
	local jala = if ojo > 0.82 then 1 elseif ojo > 0.3 then 0.45 + (ojo - 0.3) * 1.05 else 0.26
	if pared and ojo < 0.82 then
		-- balanceo: el impulso sigue el arco hacia donde miras
		local tan = look - u * look:Dot(u)
		if tan.Magnitude > 0.05 then
			v += tan.Unit * G.balanceo * math.clamp(1.2 - v.Magnitude / (25 * ES), 0, 1) * dt
		end
		jala = 0.12
	end
	local vu = v:Dot(u)
	v += u * G.jala * jala * math.clamp(1.25 - vu / G.tope, 0, 1) * dt
	largo = math.min(largo, dist) - (if jala > 0.4 then 3 else 1) * ES * dt * (if pared and jala < 0.2 then 0.3 else 1)
	vu = v:Dot(u)
	if dist > largo and vu < 0 then
		v -= u * vu * math.min(1, dt * 25)
	end
	-- al llegar a la orilla de un techo, justo el empujón que falta para caer arriba
	local dh, vh = Vector3.new(d.X, 0, d.Z).Magnitude, Vector3.new(v.X, 0, v.Z).Magnitude
	if sube > 1.2 * ES and dh < math.max(9 * ES, vh * 0.8) and d.Y > 0.3 and v:Dot(u) > 6 * ES then
		local quiero = math.min(d.Y / math.max(dh / math.max(6 * ES, vh), 0.12), 17 * ES)
		if v.Y < quiero then
			v += Vector3.new(0, (quiero - v.Y) * math.min(1, dt * 9), 0)
		end
	end
	if v.Magnitude > 34 * ES then
		v = v.Unit * 34 * ES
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
	if dist < 2.6 * ES or t > G.duraMax or (t > 0.35 and vu < -6 * ES and ojo < -0.4) then
		fuera(true)
	elseif h.Jump then
		fuera(true)
		r.AssemblyLinearVelocity += Vector3.new(0, 2.4 * ES, 0)
	end
end)

-- ---------- doble salto ----------
-- uno por vuelo: se vuelve a tener al tocar el piso o al engancharse. Pide un momento en el aire para no gastarse con el primer salto
local aire, usado, solto = 0, false, false -- solto: ya dejó de apretar el primer salto
RunService.Heartbeat:Connect(function(dt)
	local h = partes()
	if h and h.FloorMaterial == Enum.Material.Air and estado == "nada" then
		aire += dt
		solto = solto or not h.Jump
	else
		aire, usado, solto = 0, false, false
	end
end)
local function dobla()
	local h, r = partes()
	if not h or not r or usado or not solto or aire < 0.22 or estado ~= "nada" or h.SeatPart or not yo:GetAttribute("DobleSalto") then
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
UserInputService.JumpRequest:Connect(dobla)

yo.CharacterAdded:Connect(function()
	estado, carga, orilla = "nada", G.cargas, nil
end)

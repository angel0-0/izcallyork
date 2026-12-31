--!strict
-- Física del auto que manejas: cuatro rayos hacia el piso hacen de suspensión y llantas. Corre aquí para que responda de inmediato.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage:WaitForChild("Compartido"):WaitForChild("Config"))

local yo = Players.LocalPlayer
local ES = Config.E
local volante = 0
local volcado = 0 -- segundos de cabeza y quieto
local UserInputService = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")
local alza = false -- caballito: E, L1 o el botón, solo en moto
local hayBoton = false
local function botonCaballito(si: boolean)
	if si == hayBoton then
		return
	end
	hayBoton, alza = si, false
	if si then
		ContextActionService:BindAction("Caballito", function(_, s)
			alza = s == Enum.UserInputState.Begin
			return Enum.ContextActionResult.Pass
		end, UserInputService.TouchEnabled, Enum.KeyCode.E, Enum.KeyCode.ButtonL1)
		ContextActionService:SetTitle("Caballito", "Caballito")
		ContextActionService:SetPosition("Caballito", UDim2.new(1, -170, 1, -170))
	else
		ContextActionService:UnbindAction("Caballito")
	end
end

local function auto(): (Model?, BasePart?, VehicleSeat?)
	local c = yo.Character
	local h = c and c:FindFirstChildOfClass("Humanoid")
	local s = h and h.SeatPart
	if s and s:IsA("VehicleSeat") and s.Name == "Volante" and s.Parent and s.Parent:IsA("Model") then
		local ch = s.Parent:FindFirstChild("Chasis")
		return s.Parent, if ch and ch:IsA("BasePart") then ch else nil, s
	end
	return nil, nil, nil
end

-- ---------- turbo y velocímetro ----------
local TINTA, PAPEL, AMA, ROJO = Color3.fromHex("1b1620"), Color3.fromHex("f6ecd2"), Color3.fromHex("f7c531"), Color3.fromHex("e2442f")
local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.Enabled, gui.DisplayOrder = "Tablero", false, false, -1
gui.Parent = yo:WaitForChild("PlayerGui")
local caja = Instance.new("Frame")
caja.AnchorPoint, caja.Position, caja.Size = Vector2.new(1, 1), UDim2.new(1, -16, 1, -14), UDim2.fromOffset(150, 78)
caja.BackgroundColor3, caja.BorderSizePixel = PAPEL, 0
local filo = Instance.new("UIStroke")
filo.Thickness, filo.Color, filo.Parent = 3, TINTA, caja
caja.Parent = gui
local num = Instance.new("TextLabel")
num.Size, num.Position, num.BackgroundTransparency = UDim2.new(1, -16, 0, 48), UDim2.fromOffset(8, 2), 1
num.Font, num.TextSize, num.TextColor3, num.TextXAlignment, num.RichText = Enum.Font.Bangers, 44, TINTA, Enum.TextXAlignment.Right, true
num.Parent = caja
local fondo = Instance.new("Frame")
fondo.Position, fondo.Size, fondo.BackgroundColor3, fondo.BorderSizePixel = UDim2.fromOffset(10, 56), UDim2.new(1, -20, 0, 12), Color3.fromHex("6d6675"), 0
local filo2 = filo:Clone()
filo2.Thickness, filo2.Parent = 2, fondo
fondo.Parent = caja
local lleno = Instance.new("Frame")
lleno.BackgroundColor3, lleno.BorderSizePixel, lleno.Parent = AMA, 0, fondo
local tanque, pide, usando = 1, false, false
local TU = Config.Turbo
local hayTurbo = false
local function botonTurbo(si: boolean)
	if si == hayTurbo then
		return
	end
	hayTurbo, pide = si, false
	gui.Enabled = si
	-- en teléfono esa esquina es de los botones
	caja.Position = if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then UDim2.new(1, -16, 0, 90) else UDim2.new(1, -16, 1, -14)
	caja.AnchorPoint = if caja.Position.Y.Scale == 0 then Vector2.new(1, 0) else Vector2.new(1, 1)
	if si then
		ContextActionService:BindAction("Turbo", function(_, s)
			pide = s == Enum.UserInputState.Begin
			return Enum.ContextActionResult.Pass
		end, UserInputService.TouchEnabled, Enum.KeyCode.LeftShift, Enum.KeyCode.ButtonR1)
		ContextActionService:SetTitle("Turbo", "Turbo")
		ContextActionService:SetPosition("Turbo", UDim2.new(1, -240, 1, -170))
	else
		ContextActionService:UnbindAction("Turbo")
	end
end
-- lo que sale del escape y de las llantas: solo se ve en tu pantalla
local fuego: ParticleEmitter, polvo: ParticleEmitter
local cola = Instance.new("Attachment")
do
	local function chorro(color: ColorSequence, tam: NumberSequence, vida: NumberRange): ParticleEmitter
		local p = Instance.new("ParticleEmitter")
		p.Texture, p.Color, p.Size, p.Lifetime = "rbxasset://textures/particles/smoke_main.dds", color, tam, vida
		p.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
		p.Rate, p.Speed, p.SpreadAngle, p.EmissionDirection = 0, NumberRange.new(10, 18), Vector2.new(16, 16), Enum.NormalId.Back
		p.Rotation = NumberRange.new(0, 360)
		p.Parent = cola
		return p
	end
	fuego = chorro(ColorSequence.new(Color3.fromHex("5fd0ff"), Color3.fromHex("ff8a2a")), NumberSequence.new(1.1, 0.2), NumberRange.new(0.15, 0.3))
	fuego.LightEmission = 1
	polvo = chorro(ColorSequence.new(Color3.fromHex("c2a068")), NumberSequence.new(1.2, 4.5), NumberRange.new(0.5, 0.9))
end

-- qué hay bajo la llanta: los nombres y materiales los pone genera.mjs
local function suelo(q: RaycastResult): any
	local n = q.Instance.Name
	if n == "Banqueta" or n == "Andador" then
		return Config.Suelos.banqueta
	elseif n == "Suelo" then
		return if q.Material == Enum.Material.Grass then Config.Suelos.pasto else Config.Suelos.tierra
	end
	return nil
end

RunService.PreSimulation:Connect(function(dt)
	local m, ch, s = auto()
	if not m or not ch or not s or ch.Anchored then
		volante = 0
		botonCaballito(false)
		botonTurbo(false)
		cola.Parent = nil
		local cam = Workspace.CurrentCamera
		if cam and math.abs(cam.FieldOfView - 70) > 0.05 then
			cam.FieldOfView += (70 - cam.FieldOfView) * math.min(1, dt * 6)
		end
		usando = false
		tanque = math.min(1, tanque + dt / TU.llena)
		return
	end
	dt = math.min(dt, 1 / 30)
	local F = (Config.Autos :: any)[m:GetAttribute("Tipo")]
	botonCaballito(F.moto == true)
	botonTurbo(true)
	if cola.Parent ~= ch then
		cola.Parent = ch
		cola.Position = Vector3.new(0, -ch.Size.Y * 0.35, ch.Size.Z / 2)
	end
	local M, g = ch.AssemblyMass, Workspace.Gravity
	local cf, v = ch.CFrame, ch.AssemblyLinearVelocity
	local ad, der, arr = cf.LookVector, cf.RightVector, cf.UpVector
	-- la moto empuja siempre hacia arriba del mundo, aunque vaya acostada
	if F.moto then
		arr = Vector3.yAxis
	end
	local vel = v:Dot(ad)
	local gas, giro = s.ThrottleFloat, s.SteerFloat
	local ni, re = (yo:GetAttribute("Mejora_ni") or 0) :: number, (yo:GetAttribute("Mejora_re") or 0) :: number
	-- vacío hay que esperar a que junte un poco: así no tartamudea
	usando = pide and gas > 0 and tanque > (if usando then 0 else 0.12)
	tanque = math.clamp(tanque + (if usando then -dt / (TU.dura * (1 + TU.masDura * ni)) else dt * (1 + TU.masLlena * re) / TU.llena), 0, 1)
	fuego.Rate = if usando then 90 else 0
	num.Text = `{math.floor(v.Magnitude / ES * 3.6 + 0.5)}<font size="18"> km/h</font>`
	lleno.Size = UDim2.fromScale(tanque, 1)
	lleno.BackgroundColor3 = if usando then ROJO else AMA
	local cam = Workspace.CurrentCamera
	if cam then
		cam.FieldOfView += (70 + (if usando then 14 else 0) - cam.FieldOfView) * math.min(1, dt * 5)
	end
	local sucio: any = nil
	local topeG = math.rad(F.giro) / (1 + math.abs(vel) / (13 * ES))
	volante += math.clamp(giro * topeG - volante, -2.2 * dt, 2.2 * dt)
	m:SetAttribute("Giro", volante)
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = { m, yo.Character :: Instance }
	rp.RespectCanCollide = true
	local largo, tocan = F.centro * ES, 0
	for i, q in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
		local p = cf:PointToWorldSpace(Vector3.new(q[1] * F.via / 2, 0, q[2] * F.eje / 2) * ES)
		local r = Workspace:Raycast(p, -arr * (largo + 0.35 * ES), rp)
		if not r then
			continue
		end
		tocan += 1
		local vp = ch:GetVelocityAtPosition(p)
		-- resorte y amortiguador por llanta, en aceleración para que no dependa del peso
		local a = math.clamp(g + (largo - r.Distance) * 95 - vp:Dot(arr) * 13, 0, g * 5)
		local f = arr * a
		-- agarre: frena lo que va de lado, hasta donde alcanza la carga de esa llanta
		local dir = if q[2] < 0 then (CFrame.fromAxisAngle(arr, -volante) * ad) else ad
		local n = r.Normal
		dir = (dir - n * dir:Dot(n)).Unit
		local lado = dir:Cross(n).Unit
		local S = suelo(r)
		sucio = sucio or (if S and S.polvo then S else nil)
		local mu = F.agarre * (if q[2] < 0 then 1 else 0.94) * (if S then S.mu else 1)
		local lat = math.clamp(-vp:Dot(lado) / dt * 0.45, -a * mu, a * mu)
		local va = vp:Dot(dir)
		local lon
		if gas ~= 0 and (va * gas > -2 * ES) then
			local tope = if gas > 0 then math.min(F.vel * (if usando then TU.tope else 1), Config.VelMaxAuto / ES * 0.95) * ES else 9 * ES
			lon = gas * F.fuerza * (if usando then TU.empuja else 1) * ES * math.clamp(1 - math.abs(va) / tope, 0, 1)
		elseif gas ~= 0 then
			lon = -math.sign(va) * 11 * ES -- freno
		else
			-- sin acelerar: se frena poco a poco, y casi parado se queda quieto aunque haya pendiente
			local k = if math.abs(va) < 2.5 * ES then 7 * ES else 1.6 * ES
			lon = math.clamp(-va / dt * 0.2, -k, k)
		end
		if S and math.abs(va) > 1 then
			-- fuera del pavimento cuesta rodar, y más mientras más rápido
			local mps = math.abs(va) / ES
			lon -= math.sign(va) * math.min((S.d + S.q * mps * mps) * g, math.abs(va) / dt * 0.3)
			lon = math.clamp(lon, -a * math.max(mu, 0.4), a * math.max(mu, 0.4))
		end
		f += lado * lat + dir * lon
		ch:ApplyImpulseAtPosition(f * M / 4 * dt, p - arr * largo * 0.45)
	end
	if F.moto then
		-- para dar vuelta se acuesta con todo y quien la maneja; al soltar se levanta sola
		local w = ch.AssemblyAngularVelocity
		local quiere = math.clamp(math.atan(vel * w.Y / g), -0.7, 0.7) -- a la izquierda es positivo
		local esta = math.asin(math.clamp(der.Y, -1, 1))
		local rueda = w:Dot(ad)
		w += ad * (math.clamp((esta - quiere) * 9, -5, 5) - rueda) * math.min(1, dt * 18)
		if alza and vel > 4 * ES and gas >= 0 then
			-- levanta la de adelante y la sostiene; al soltar, el peso la baja
			local lomo = math.asin(math.clamp(ad.Y, -1, 1))
			local nariz = w:Dot(der)
			w += der * (math.clamp((0.62 - lomo) * 7, -4, 4) - nariz) * math.min(1, dt * 14)
		end
		ch.AssemblyAngularVelocity = w
	end
	polvo.Rate = if sucio and tocan > 0 then math.clamp((v.Magnitude / ES - 4) * 4, 0, 60) else 0
	if sucio then
		polvo.Color = ColorSequence.new(Color3.fromHex(sucio.polvo))
	end
	-- aire
	ch:ApplyImpulse(-v * v.Magnitude * 0.0006 * M * dt)
	if tocan == 0 then
		ch:ApplyAngularImpulse(-ch.AssemblyAngularVelocity * M * 2 * dt)
	end
	-- volteado y quieto: se endereza solo, también boca arriba
	volcado = if cf.UpVector.Y < 0.25 and v.Magnitude < 4 then volcado + dt else 0
	if volcado > 1 then
		volcado = 0
		local plano = Vector3.new(ad.X, 0, ad.Z)
		plano = if plano.Magnitude > 0.1 then plano.Unit else Vector3.zAxis
		ch.CFrame = CFrame.lookAt(ch.Position + Vector3.new(0, 4, 0), ch.Position + Vector3.new(0, 4, 0) + plano)
		ch.AssemblyAngularVelocity = Vector3.zero
	end
end)

-- ---------- las llantas de todos los autos giran aquí, a la vista ----------
local ang: { [Model]: number } = {}
RunService.PreRender:Connect(function(dt)
	for _, o in CollectionService:GetTagged("Carro") do
		local m = o :: Model
		local ch, vis = m:FindFirstChild("Chasis"), m:FindFirstChild("Vista")
		if not ch or not ch:IsA("BasePart") or not vis then
			ang[m] = nil
			continue
		end
		local F = (Config.Autos :: any)[m:GetAttribute("Tipo")]
		local vel = ch.AssemblyLinearVelocity:Dot(ch.CFrame.LookVector)
		ang[m] = ((ang[m] or 0) + vel * dt / (F.radio * ES)) % (2 * math.pi)
		for _, w in vis:GetDescendants() do
			if w:IsA("Weld") and w:GetAttribute("Rueda") then
				local base = w:GetAttribute("Rueda") :: CFrame
				w.C0 = base * CFrame.Angles(0, if w:GetAttribute("Frente") then -((m:GetAttribute("Giro") :: number?) or 0) else 0, 0) * CFrame.Angles(-ang[m], 0, 0)
			end
		end
	end
end)

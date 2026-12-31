--!strict
-- Autos estacionados que cualquiera puede manejar. Vacíos quedan anclados; al subirse, quien maneja calcula la física
-- en su teléfono (cliente/Manejo) y el servidor solo vigila la velocidad.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.Compartido.Config)
local Catalogo = require(ReplicatedStorage.Compartido.Catalogo)
local Zona = require(ReplicatedStorage.Compartido.Zona)

local Datos = require(script.Parent.Datos)
local Retos = require(script.Parent.Retos)
local Aviso: RemoteEvent = ReplicatedStorage.Remotos.Aviso

local Vehiculos = {}
local ES = Config.E

local function quieto(ch: BasePart)
	ch.AssemblyLinearVelocity, ch.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
	ch.Anchored = true
end

-- color de la pintura que trae puesta quien maneja, o nil si no trae
local function pintura(j: Player): Color3?
	local id = j:GetAttribute("Pintura")
	local cosa = if type(id) == "string" then Catalogo.Cosas[id] else nil
	return if cosa and cosa.tipo == "v" then cosa.color else nil
end

function Vehiculos.crea(tipo: string, lugar: CFrame, color: Color3): Model
	local F = (Config.Autos :: any)[tipo]
	local m = Instance.new("Model")
	m.Name = "Carro"
	m:SetAttribute("Tipo", tipo)
	m:SetAttribute("Color", color)
	m:SetAttribute("Casa", lugar * CFrame.new(0, F.centro * ES, 0))
	local ch = Instance.new("Part")
	ch.Name = "Chasis"
	ch.Size = Vector3.new(F.ancho * 0.94, F.alto * 0.46, F.largo * 0.96) * ES
	ch.Transparency = 1
	ch.CustomPhysicalProperties = PhysicalProperties.new(0.7, 0.05, 0.1, 100, 1)
	ch.CFrame = lugar * CFrame.new(0, F.centro * ES, 0)
	ch.Anchored = true
	ch.Parent = m
	-- techo: para pararse encima y para que no se meta en la cabina
	local te = Instance.new("Part")
	te.Name = "Techo"
	te.Size = Vector3.new(F.ancho * 0.8, F.alto * 0.4, F.largo * 0.42) * ES
	te.Transparency, te.Massless = 1, true
	te.CFrame = ch.CFrame * CFrame.new(0, F.alto * 0.42 * ES, F.largo * 0.04 * ES)
	te.CanCollide, te.CanQuery = not F.moto, not F.moto -- las motos no tienen techo
	te.Parent = m
	local as = Instance.new("VehicleSeat")
	as.Name = "Volante"
	as.Size = Vector3.new(2, 0.4, 2)
	as.Transparency, as.Massless, as.CanCollide = 1, true, false
	as.MaxSpeed, as.Torque, as.TurnSpeed, as.HeadsUpDisplay = 0, 0, 0, false
	as.CFrame = ch.CFrame * (if F.moto then CFrame.new(0, 0.2 * ES, 0.22 * ES) else CFrame.new(-F.ancho * 0.2 * ES, -0.4, F.largo * 0.02 * ES))
	as.Parent = m
	for _, p in { te, as } :: { BasePart } do
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1, w.Parent = ch, p, ch
	end
	local pr = Instance.new("ProximityPrompt")
	pr.Name, pr.ActionText, pr.ObjectText = "Subirse", "Manejar", F.nombre
	pr.KeyboardKeyCode = Enum.KeyCode.F
	pr.HoldDuration, pr.MaxActivationDistance, pr.RequiresLineOfSight = 0.25, 12, false
	pr.Parent = ch
	m.PrimaryPart = ch
	m.Parent = Workspace:FindFirstChild("Autos") or Workspace
	CollectionService:AddTag(m, "Carro")

	pr.Triggered:Connect(function(j)
		local c = j.Character
		local h = c and c:FindFirstChildOfClass("Humanoid")
		local r = c and c:FindFirstChild("HumanoidRootPart")
		if h and h.Health > 0 and r and r:IsA("BasePart") and not as.Occupant and (r.Position - ch.Position).Magnitude < 12 * ES then
			as:Sit(h)
		end
	end)
	-- pintura de quien maneja: solo apariencia, y al bajarse el vehículo recupera su color
	local oyePintura: RBXScriptConnection? = nil
	local function pinta(j: Player?)
		if oyePintura then
			oyePintura:Disconnect()
			oyePintura = nil
		end
		if j then
			oyePintura = j:GetAttributeChangedSignal("Pintura"):Connect(function()
				m:SetAttribute("Color", pintura(j) or color)
			end)
		end
		m:SetAttribute("Color", (if j then pintura(j) else nil) or color)
	end
	if F.moto then
		task.spawn(function()
			local metros, antes, baja = 0, ch.Position, 0
			while m.Parent do
				task.wait(if as.Occupant then 0.1 else 0.5)
				local h = as.Occupant
				local j = if h then Players:GetPlayerFromCharacter(h.Parent) else nil
				local p = ch.Position
				local d = (p - antes).Magnitude / ES
				antes = p
				local arriba = j ~= nil and ch.CFrame.LookVector.Y > 0.32 and ch.CFrame.UpVector.Y > 0.3 and d < 8 and d > 0.2
				if arriba then
					metros, baja = metros + d, 0
				elseif metros > 0 then
					baja += 0.1
					-- medio segundo de tolerancia; caerse o bajarse no paga
					if baja > 0.4 or not j then
						if j and metros >= Config.Caballito.min then
							local paga = math.floor(math.min(metros * Config.Caballito.porMetro, Config.Caballito.max))
							Datos.suma(j, paga)
							Retos.pon(j, "caballito", math.floor(metros))
							Aviso:FireClient(j, `Caballito de {math.floor(metros)} m: +${paga}`)
						end
						metros, baja = 0, 0
					end
				end
			end
		end)
	end
	m.Destroying:Connect(function()
		pinta(nil)
	end)
	local tomado = 0
	as:GetPropertyChangedSignal("Occupant"):Connect(function()
		tomado += 1
		local n = tomado
		local h = as.Occupant
		local j = h and Players:GetPlayerFromCharacter(h.Parent)
		pr.Enabled = h == nil
		pinta(j or nil)
		if j then
			ch.Anchored = false
			ch:SetNetworkOwner(j)
		else
			-- sin nadie: el servidor lo frena y lo deja quieto
			if not ch.Anchored then
				ch:SetNetworkOwner(nil)
				quieto(ch)
				-- si se bajó en el aire, el auto baja al piso en vez de quedarse flotando
				local rp = RaycastParams.new()
				rp.FilterType = Enum.RaycastFilterType.Exclude
				local fuera: { Instance } = { m }
				for _, q in Players:GetPlayers() do
					if q.Character then
						table.insert(fuera, q.Character)
					end
				end
				local pat = Workspace:FindFirstChild("Patrullas")
				if pat then
					table.insert(fuera, pat)
				end
				rp.FilterDescendantsInstances = fuera
				rp.RespectCanCollide = true
				local q = Workspace:Raycast(ch.Position, Vector3.new(0, -700, 0), rp)
				if q and q.Distance > (F.centro + 0.5) * ES then
					ch.CFrame += Vector3.new(0, q.Position.Y + F.centro * ES - ch.Position.Y, 0)
				end
			end
			task.delay(90, function()
				-- abandonado lejos: regresa a su lugar
				if n == tomado and m.Parent and (ch.Position - lugar.Position).Magnitude > 20 then
					ch.CFrame = lugar * CFrame.new(0, F.centro * ES, 0)
				end
			end)
		end
	end)
	return m
end

function Vehiculos.inicia()
	local f = Instance.new("Folder")
	f.Name = "Autos"
	f.Parent = Workspace
	local COL = { "e2442f", "f7c531", "2b86c5", "f4efe2", "5fae3e", "7d4bb0" }
	for i, a in Zona.autos do
		Vehiculos.crea(a.tipo, a.lugar, Color3.fromHex(COL[(i - 1) % #COL + 1]))
	end
end

return Vehiculos

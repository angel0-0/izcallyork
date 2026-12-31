--!strict
-- El teléfono mueve su personaje para que el gancho se sienta inmediato; aquí se revisa que sea posible:
-- que lo tenga, que le queden cargas, que alcance, que haya pared donde dice y que no vaya más rápido de lo que se puede.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.Compartido.Config)
local Remoto: RemoteEvent = ReplicatedStorage.Remotos.Gancho

local G = Config.Gancho
type Estado = { carga: number, t: number, hasta: number, pos: Vector3?, tp: number, faltas: number, auto: boolean }
local E: { [Player]: Estado } = {}
local Gancho = {}

local function raizDe(j: Player): BasePart?
	local c = j.Character
	local h = c and c:FindFirstChildOfClass("Humanoid")
	local r = c and c:FindFirstChild("HumanoidRootPart")
	return if h and h.Health > 0 and r and r:IsA("BasePart") then r else nil
end

local function vector(v: any): boolean
	return typeof(v) == "Vector3" and v.X == v.X and v.Y == v.Y and v.Z == v.Z and v.Magnitude < 1e5
end

local function suelta(j: Player)
	local c = j.Character
	if c then
		c:SetAttribute("Ancla", nil)
	end
end

local function lanza(j: Player, ancla: any)
	local e, raiz = E[j], raizDe(j)
	if not e or not raiz or not vector(ancla) or not j:GetAttribute("TieneGancho") then
		return Remoto:FireClient(j, "suelta")
	end
	local largo = j:GetAttribute("CableLargo") == true
	local ahora = os.clock()
	local h = (raiz.Parent :: Model):FindFirstChildOfClass("Humanoid")
	if h and h.SeatPart then
		return Remoto:FireClient(j, "suelta") -- en un vehículo no se usa
	end
	local piso = h and h.FloorMaterial ~= Enum.Material.Air
	e.carga = math.min(if largo then G.cargasLargo else G.cargas, e.carga + (ahora - e.t) * (if piso then G.recargaPiso else G.recargaAire))
	e.t = ahora
	-- margen de carga y de distancia por el retraso de la red
	local margen = raiz.AssemblyLinearVelocity.Magnitude * 0.3 + 6
	local desde = raiz.Position + Vector3.new(0, 1.5, 0)
	local d = ancla - desde
	if e.carga < 0.7 or d.Magnitude > (if largo then G.alcanceLargo else G.alcance) + margen or d.Magnitude < 1 then
		return Remoto:FireClient(j, "suelta")
	end
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	local fuera = {}
	for _, q in Players:GetPlayers() do
		if q.Character then
			table.insert(fuera, q.Character)
		end
	end
	rp.FilterDescendantsInstances = fuera
	-- desde el cuerpo hacia el ancla debe haber algo sólido muy cerca del ancla
	local r = Workspace:Raycast(desde, d.Unit * (d.Magnitude + 4), rp)
	if not r or (r.Position - ancla).Magnitude > 5 + margen * 0.4 then
		return Remoto:FireClient(j, "suelta")
	end
	e.carga = math.max(0, e.carga - 1)
	e.hasta = ahora + G.duraMax + 2.5
	local c = j.Character
	if c then
		c:SetAttribute("Ancla", ancla) -- los demás dibujan el cable con esto
	end
end

function Gancho.entra(j: Player)
	E[j] = { carga = G.cargas, t = os.clock(), hasta = 0, pos = nil, tp = os.clock(), faltas = 0, auto = false }
end

function Gancho.sale(j: Player)
	E[j] = nil
end

-- un empujón legítimo deja ir más rápido unos segundos
function Gancho.margen(j: Player, seg: number)
	local e = E[j]
	if e then
		e.hasta = math.max(e.hasta, os.clock() + seg - 3)
	end
end

-- Al reaparecer o moverlo el servidor no cuenta como trampa
function Gancho.mueve(j: Player)
	local e = E[j]
	if e then
		e.pos = nil
	end
end

function Gancho.inicia()
	local cuenta: { [Player]: { n: number, t: number } } = {}
	Remoto.OnServerEvent:Connect(function(j, que, ancla)
		local k = cuenta[j] or { n = 0, t = os.clock() }
		cuenta[j] = k
		if os.clock() - k.t > 1 then
			k.n, k.t = 0, os.clock()
		end
		k.n += 1
		if k.n > 12 then
			return
		end
		if que == "lanza" then
			lanza(j, ancla)
		elseif que == "suelta" then
			suelta(j)
		end
	end)
	Players.PlayerRemoving:Connect(function(j)
		cuenta[j] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(0.5)
			local ahora = os.clock()
			for j, e in E do
				local raiz = raizDe(j)
				if not raiz then
					e.pos = nil
					continue
				end
				local c = j.Character :: Model
				if c:GetAttribute("Ancla") and ahora > e.hasta then
					suelta(j)
				end
				local p, h = raiz.Position, c:FindFirstChildOfClass("Humanoid")
				local auto = h ~= nil and h.SeatPart ~= nil
				if e.auto and not auto then
					e.hasta = math.max(e.hasta, ahora - 1) -- quien se baja en marcha todavía lleva vuelo
				end
				e.auto = auto
				if e.pos then
					local d = Vector3.new(p.X - e.pos.X, 0, p.Z - e.pos.Z).Magnitude / (ahora - e.tp)
					-- después de soltar todavía lleva vuelo unos segundos
					local tope = if auto then Config.VelMaxAuto elseif ahora < e.hasta + 3 then Config.VelMaxGancho else Config.VelMaxPie
					if d > tope * 1.25 then
						e.faltas += 1
						if e.faltas < 2 then
							continue -- no se acepta la posición nueva: la próxima vuelta mide el promedio desde la última buena
						else
							if h and auto then
								h.Sit = false
								task.wait()
							end
							raiz.CFrame = CFrame.new(e.pos)
							raiz.AssemblyLinearVelocity = Vector3.zero
							Remoto:FireClient(j, "suelta")
							suelta(j)
							p = e.pos
							e.faltas = 0
						end
					else
						e.faltas = 0
					end
				end
				e.pos, e.tp = p, ahora
			end
		end
	end)
end

return Gancho

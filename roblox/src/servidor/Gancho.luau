--!strict
-- El teléfono mueve su personaje para que el gancho se sienta inmediato; aquí se revisa que sea posible:
-- que lo tenga, que le queden cargas, que alcance, que haya pared donde dice y que no vaya más rápido de lo que se puede.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.Compartido.Config)
local Remoto: RemoteEvent = ReplicatedStorage.Remotos.Gancho

local G = Config.Gancho
type Estado = { carga: number, t: number, hasta: number, pos: Vector3?, tp: number, faltas: number, auto: boolean, gracia: number, desde: number, vuela: number }
local E: { [Player]: Estado } = {}
local ANCLAS = { "Ancla", "Ancla2" } -- mano izquierda y mano derecha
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

-- ¿pisa algo? Se busca con un rayo: con FloorMaterial, que llega del teléfono, una vez no se pagó la cima estando de pie en ella
function Gancho.enPiso(j: Player): boolean
	local r = raizDe(j)
	if not r then
		return false
	end
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = { r.Parent :: Instance }
	rp.RespectCanCollide = true
	for _, d in { Vector3.zero, Vector3.new(1.2, 0, 0), Vector3.new(-1.2, 0, 0), Vector3.new(0, 0, 1.2), Vector3.new(0, 0, -1.2) } do
		if Workspace:Raycast(r.Position + d, Vector3.new(0, -4.2, 0), rp) then
			return true
		end
	end
	return false
end

-- sin número, las dos manos
local function suelta(j: Player, cual: number?)
	local c = j.Character
	if c then
		for i, a in ANCLAS do
			if cual == nil or cual == i then
				c:SetAttribute(a, nil)
			end
		end
	end
end

-- cual: 1 o 2. Las cargas son las mismas para las dos manos
local function lanza(j: Player, ancla: any, cual: number)
	local e, raiz = E[j], raizDe(j)
	if not e or not raiz or not vector(ancla) or not j:GetAttribute("TieneGancho") or (cual == 2 and not j:GetAttribute("DosGanchos")) then
		return Remoto:FireClient(j, "suelta", cual)
	end
	local largo = j:GetAttribute("CableLargo") == true
	local ahora = os.clock()
	local h = (raiz.Parent :: Model):FindFirstChildOfClass("Humanoid")
	if j:GetAttribute("Noqueado") or j:GetAttribute("Preso") ~= nil then
		return Remoto:FireClient(j, "suelta", cual)
	end
	if h and h.SeatPart then
		return Remoto:FireClient(j, "suelta", cual) -- en un vehículo no se usa
	end
	local piso = Gancho.enPiso(j)
	e.carga = math.min(if largo then G.cargasLargo else G.cargas, e.carga + (ahora - e.t) * (if piso then G.recargaPiso else G.recargaAire))
	e.t = ahora
	-- margen de carga y de distancia por el retraso de la red
	local margen = math.min(raiz.AssemblyLinearVelocity.Magnitude, Config.VelMaxGancho) * 0.3 + 6
	local desde = raiz.Position + Vector3.new(0, 1.5, 0)
	local d = ancla - desde
	if e.carga < 0.7 or d.Magnitude > (if largo then G.alcanceLargo else G.alcance) + margen or d.Magnitude < 1 then
		return Remoto:FireClient(j, "suelta", cual)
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
		return Remoto:FireClient(j, "suelta", cual)
	end
	e.carga = math.max(0, e.carga - 1)
	e.hasta, e.desde, e.vuela = ahora + 2.5, ahora, ahora + 14
	local c = j.Character
	if c then
		c:SetAttribute(ANCLAS[cual], ancla) -- los demás dibujan el cable con esto
	end
end

function Gancho.entra(j: Player)
	E[j] = { carga = G.cargas, t = os.clock(), hasta = 0, pos = nil, tp = os.clock(), faltas = 0, auto = false, gracia = 0, desde = 0, vuela = 0 }
end

function Gancho.sale(j: Player)
	E[j] = nil
end

-- un empujón legítimo deja ir más rápido unos segundos
function Gancho.margen(j: Player, seg: number)
	local e = E[j]
	if e then
		e.hasta = math.max(e.hasta, os.clock() + seg - 3)
		e.vuela = math.max(e.vuela, os.clock() + seg + 6)
	end
end

-- Al reaparecer o moverlo el servidor no cuenta como trampa
function Gancho.mueve(j: Player)
	local e = E[j]
	if e then
		-- un momento sin revisar: del teléfono todavía puede llegar la posición de antes
		e.pos, e.faltas, e.gracia = nil, 0, os.clock() + 0.7
	end
end

local function vigila(j: Player, e: Estado, ahora: number)
	local raiz = raizDe(j)
	if not raiz or ahora < e.gracia then
		e.pos = nil
		return
	end
	local c = j.Character :: Model
	local colgado = false
	for i, a in ANCLAS do
		local ancla = c:GetAttribute(a)
		if typeof(ancla) == "Vector3" then
			-- se puede colgar cuanto quiera, pero cerca de donde enganchó
			if (ancla - raiz.Position).Magnitude <= G.alcanceLargo + 40 then
				colgado = true
			elseif ahora > e.hasta then
				suelta(j, i)
			end
		end
	end
	if colgado then
		e.hasta, e.vuela = math.max(e.hasta, ahora + 1), ahora + 14
	end
	local p, h = raiz.Position, c:FindFirstChildOfClass("Humanoid")
	if not vector(p) then
		return -- posición inválida: se queda la última buena
	end
	local auto = h ~= nil and h.SeatPart ~= nil
	-- quien se soltó y sigue en el aire conserva su vuelo, hasta 14 segundos
	if h and not auto and ahora < e.hasta + 3 and ahora < e.vuela and not Gancho.enPiso(j) then
		e.hasta = math.max(e.hasta, ahora - 1.5)
	end
	if e.auto and not auto then
		e.hasta = math.max(e.hasta, ahora - 1) -- quien se baja en marcha todavía lleva vuelo
	end
	e.auto = auto
	if e.pos then
		local d = Vector3.new(p.X - e.pos.X, 0, p.Z - e.pos.Z).Magnitude / (ahora - e.tp)
		-- después de soltar todavía lleva vuelo unos segundos
		local tope = if auto then Config.VelMaxAuto elseif ahora < e.hasta + 3 then Config.VelMaxGancho else Config.VelMaxPie
		if not (d <= tope * 1.25) then -- así también cae una posición inválida (NaN)
			e.faltas += 1
			if e.faltas < 2 then
				return -- no se acepta la posición nueva: la próxima vuelta mide el promedio desde la última buena
			else
				if h and auto then
					h.Sit = false
					task.wait()
				end
				local buena = e.pos
				if E[j] ~= e or not buena or not raiz.Parent then
					e.faltas = 0 -- en ese cuadro lo movió el servidor
					return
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

function Gancho.inicia()
	local cuenta: { [Player]: { n: number, t: number } } = {}
	Remoto.OnServerEvent:Connect(function(j, que, ancla, cual)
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
			lanza(j, ancla, if cual == 2 then 2 else 1)
		elseif que == "suelta" then
			-- al soltar, el número de la mano viene en el lugar del ancla
			suelta(j, if ancla == 1 or ancla == 2 then ancla else nil)
			-- soltarse en buen momento del balanceo regresa la carga, como en el teléfono
			local e, r = E[j], raizDe(j)
			if e and r and e.desde > 0 and os.clock() - e.desde > 0.3 and r.AssemblyLinearVelocity.Magnitude > 9 * Config.E then
				e.carga = math.min(if j:GetAttribute("CableLargo") then G.cargasLargo else G.cargas, e.carga + 1)
			end
			if e then
				e.desde = 0
			end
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
				-- un error con una persona no debe apagar la vigilancia de las demás
				local ok, falla = pcall(vigila, j, e, ahora)
				if not ok then
					e.pos = nil
					warn("Gancho:", falla)
				end
			end
		end
	end)
end

return Gancho

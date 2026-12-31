--!strict
-- Chambas de la calle: autos descompuestos (Mecánico), gente mareada (Paramédico), autos mal estacionados (Tránsito),
-- cajas de la bodega (Contrabandista) y el auto pedido (Robacarros). El servidor pone los llamados, revisa y paga;
-- cliente/Llamados los dibuja y solo enseña los de tu bando.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.Compartido.Config)
local Zona = require(ReplicatedStorage.Compartido.Zona)
local Datos = require(script.Parent.Datos)
local Rangos = require(script.Parent.Rangos)
local Retos = require(script.Parent.Retos)
local Buscado = require(script.Parent.Buscado)
local Encargos = require(script.Parent.Encargos)
local Robos = require(script.Parent.Robos)
local Aviso: RemoteEvent = ReplicatedStorage.Remotos.Aviso

local ES = Config.E
type Tipo = { chamba: string, bando: string, cuantos: number, accion: string, que: string, dura: number, paga: number, puntos: number, dice: string, calle: boolean }
local TIPOS: { [string]: Tipo } = {
	mecanico = { chamba = "Mecanico", bando = "Civiles", cuantos = 2, accion = "Reparar", que = "Auto descompuesto", dura = 3, paga = 80, puntos = 14, dice = "Quedó como nuevo", calle = true },
	paramedico = { chamba = "Paramedico", bando = "Civiles", cuantos = 2, accion = "Atender", que = "Persona mareada", dura = 3, paga = 75, puntos = 14, dice = "Ya se siente mejor", calle = false },
	transito = { chamba = "Transito", bando = "Policias", cuantos = 3, accion = "Multar", que = "Auto mal estacionado", dura = 2.5, paga = 70, puntos = 13, dice = "Multa puesta", calle = true },
	pista = { chamba = "Investigador", bando = "Policias", cuantos = 2, accion = "Revisar", que = "Pista", dura = 2.5, paga = 65, puntos = 13, dice = "Pista guardada", calle = false },
}
local Llamados = {}
local casa: Folder
local usados: { [CFrame | Vector3]: boolean } = {}
local cuantos: { [string]: number } = {}
local empezo: { [Player]: { p: Instance, t: number } } = {}
local espera: { [Player]: number } = {} -- para sacar otra caja
local azar = Random.new()

local function raiz(j: Player): BasePart?
	local c = j.Character
	local r = c and c:FindFirstChild("HumanoidRootPart")
	local h = c and c:FindFirstChildOfClass("Humanoid")
	return if r and r:IsA("BasePart") and h and h.Health > 0 then r else nil
end
local function bando(j: Player): string
	return if j.Team then j.Team.Name else ""
end
local function libre(j: Player): boolean
	return not Robos.preso(j) and not j:GetAttribute("Noqueado") and Datos.de(j) ~= nil
end

local function aviso(p: BasePart, accion: string, que: string, dura: number, f: (Player) -> ())
	local pr = Instance.new("ProximityPrompt")
	pr.ActionText, pr.ObjectText, pr.KeyboardKeyCode = accion, que, Enum.KeyCode.F
	pr.HoldDuration, pr.MaxActivationDistance, pr.RequiresLineOfSight = dura, 11, false
	pr.PromptButtonHoldBegan:Connect(function(j)
		empezo[j] = { p = pr, t = os.clock() }
	end)
	pr.Triggered:Connect(function(j)
		local e, r = empezo[j], raiz(j)
		empezo[j] = nil
		-- el teléfono dispara el aviso: se revisan el tiempo y la distancia
		if e and e.p == pr and os.clock() - e.t > dura * 0.8 and r and (r.Position - p.Position).Magnitude < 20 and libre(j) then
			f(j)
		end
	end)
	pr.Parent = p
end

-- los puntos de la banqueta a veces quedan pegados a una casa: se busca hacia dónde está la calle y se mira hacia allá
local function haciaLaCalle(p: Vector3): CFrame
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	local ciudad = Workspace:FindFirstChild("Ciudad")
	rp.FilterDescendantsInstances = if ciudad then { ciudad } else {}
	for _, r in { 1.6, 2.4, 3.4 } do
		for i = 0, 11 do
			local d = Vector3.new(math.sin(i * math.pi / 6), 0, math.cos(i * math.pi / 6))
			local q = Workspace:Raycast(p + d * r * ES + Vector3.new(0, 6, 0), Vector3.new(0, -14, 0), rp)
			if q and q.Instance.Name == "Calle" then
				local cf = CFrame.lookAt(p, p + d) * CFrame.new(0, 2, -0.35 * ES)
				-- a un lado del punto, porque ahí mismo esperan taxi; si no hay banqueta, se queda
				for _, x in { 2.4, -2.4 } do
					local otro = cf * CFrame.new(x * ES, 0, 0)
					local piso = Workspace:Raycast(otro.Position + Vector3.new(0, 5, 0), Vector3.new(0, -14, 0), rp)
					if piso and piso.Instance.Name == "Banqueta" then
						return otro + Vector3.new(0, piso.Position.Y + 2 - otro.Position.Y, 0)
					end
				end
				return cf
			end
		end
	end
	return CFrame.new(p + Vector3.new(0, 2, 0))
end

local function pone(id: string)
	local T = TIPOS[id]
	local L: { any } = {}
	for _, q in (if T.calle then Zona.huecos else Zona.entregas) :: { any } do
		if usados[q] then
			continue
		end
		local en = if typeof(q) == "CFrame" then q.Position else q
		local solo = true
		for _, j in Players:GetPlayers() do
			local r = raiz(j)
			solo = solo and not (r and (r.Position - en).Magnitude < 25 * ES) -- que nadie lo vea aparecer
		end
		if solo then
			table.insert(L, q)
		end
	end
	if #L == 0 then
		return
	end
	local q = L[azar:NextInteger(1, #L)]
	usados[q] = true
	cuantos[id] = (cuantos[id] or 0) + 1
	local p = Instance.new("Part")
	p.Name, p.Size, p.Transparency = "Llamado", Vector3.one, 1
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.CFrame = if typeof(q) == "CFrame" then q * CFrame.new(0, 2, 0) else haciaLaCalle(q)
	p:SetAttribute("Tipo", id)
	p:SetAttribute("Bando", T.bando)
	p:SetAttribute("N", azar:NextInteger(1, 1e6))
	p:SetAttribute("Texto", T.que)
	local hecho = false
	aviso(p, T.accion, T.que, T.dura, function(j)
		if hecho then
			return
		elseif bando(j) ~= T.bando then
			return Aviso:FireClient(j, `Eso es chamba de {(Config.Chambas :: any)[T.chamba].nombre}.`)
		end
		hecho = true
		local paga = math.floor(T.paga * azar:NextNumber(0.85, 1.25) * Rangos.extra(j, T.chamba))
		Datos.suma(j, paga)
		Retos.suma(j, "llamados")
		local dice = `{T.dice}: +${paga}`
		if id == "pista" then
			-- la pista dice qué tan lejos anda quien más estrellas trae
			local peor: Player?, n = nil, 0
			for _, q in Players:GetPlayers() do
				if Buscado.nivel(q) > n and raiz(q) then
					peor, n = q, Buscado.nivel(q)
				end
			end
			local a, b = if peor then raiz(peor) else nil, raiz(j)
			if peor and a and b then
				dice ..= `. {peor.DisplayName} anda a {math.floor((a.Position - b.Position).Magnitude / ES / 10 + 0.5) * 10} m.`
			end
		end
		Aviso:FireClient(j, dice)
		Rangos.gana(j, T.chamba, T.puntos)
		p:SetAttribute("Hecho", true)
		local pr = p:FindFirstChildOfClass("ProximityPrompt")
		if pr then
			pr.Enabled = false
		end
		task.delay(6, function()
			p:Destroy()
			cuantos[id] -= 1
			task.wait(20)
			usados[q] = nil :: any
		end)
	end)
	p.Parent = casa
end

-- ---------- cajas de la bodega ----------
local function bodega()
	local p = Instance.new("Part")
	p.Name, p.Size, p.Color, p.Material = "CargaBodega", Vector3.new(4.5, 4, 4.5), Color3.fromHex("8a5a34"), Enum.Material.WoodPlanks
	p.Anchored = true
	p.Position = Zona.bodega + Vector3.new(0, 2, 0)
	p.Parent = Workspace
	aviso(p, "Sacar una caja (Barrio)", "Cohetes sin permiso", 1.5, function(j)
		if bando(j) ~= "Barrio" then
			return Aviso:FireClient(j, "Aquí no hay nada que ver.")
		end
		local falta = (espera[j] or 0) - os.clock()
		if j:GetAttribute("Destino") == nil and falta > 0 then
			return Aviso:FireClient(j, `Están empacando la siguiente: {math.ceil(falta)} s.`)
		end
		if Encargos.toma(j, "Contrabandista", 1.5) then
			espera[j] = os.clock() + 25
			Buscado.falta(j, 1, "caja")
		end
	end)
end

-- ---------- golpe del día ----------
local function golpe()
	-- el lugar sale de la fecha: igual en todos los servidores, y cambia a medianoche (hora universal)
	local L: { Vector3 } = {}
	for _, p in Zona.entregas :: { Vector3 } do
		if (p - Zona.bodega).Magnitude > 110 * ES then
			table.insert(L, p)
		end
	end
	if #L == 0 then
		return
	end
	local NOMBRE = { "la tortillería", "la joyería", "la casa de empeño", "el banco chiquito", "la dulcería", "la tienda de discos" }
	local dia = os.time() // 86400
	local p = Instance.new("Part")
	p.Name, p.Size, p.Color, p.Material = "GolpeDelDia", Vector3.new(4, 5, 3.6), Color3.fromHex("f7c531"), Enum.Material.Metal
	p.Anchored = true
	p:SetAttribute("Nombre", NOMBRE[dia % #NOMBRE + 1])
	p:SetAttribute("Listo", true)
	p.CFrame = haciaLaCalle(L[(dia * 7) % #L + 1]) * CFrame.new(0, 0.5, 0.9)
	p.Parent = Workspace
	aviso(p, "Dar el golpe del día (Barrio)", "Caja de " .. (p:GetAttribute("Nombre") :: string), Config.Golpe.dura, function(j)
		if not p:GetAttribute("Listo") then
			return Aviso:FireClient(j, "Ya la vaciaron. Vuelve más tarde.")
		elseif bando(j) ~= "Barrio" then
			return Aviso:FireClient(j, "Esta caja no es asunto tuyo.")
		end
		if Robos.golpe(j) then
			p:SetAttribute("Listo", false)
			task.delay(Config.Golpe.espera, function()
				p:SetAttribute("Listo", true)
			end)
		end
	end)
end

-- ---------- auto pedido ----------
local pedido: Model? = nil
local function chasis(m: Model): BasePart?
	local ch = m:FindFirstChild("Chasis")
	return if ch and ch:IsA("BasePart") then ch else nil
end
local function pide()
	local f = Workspace:FindFirstChild("Autos")
	local L: { Model } = {}
	for _, m in if f then f:GetChildren() else {} do
		local s, ch = m:FindFirstChild("Volante"), if m:IsA("Model") then chasis(m) else nil
		if m:IsA("Model") and s and s:IsA("VehicleSeat") and not s.Occupant and ch and (ch.Position - Zona.bodega).Magnitude > 80 * ES then
			table.insert(L, m)
		end
	end
	pedido = if #L > 0 then L[azar:NextInteger(1, #L)] else nil
	if pedido then
		pedido:SetAttribute("Pedido", true)
	end
end
local function quitaPedido()
	if pedido then
		pedido:SetAttribute("Pedido", nil)
	end
	pedido = nil
end
local avisado: Player? = nil
local quieto = 0
local function revisaPedido(dt: number)
	local m = pedido
	local ch = if m then chasis(m) else nil
	local s = if m then m:FindFirstChild("Volante") else nil
	if not m or not ch or not s or not s:IsA("VehicleSeat") then
		return
	end
	local h = s.Occupant
	local j = if h then Players:GetPlayerFromCharacter(h.Parent) else nil
	if not j or bando(j) ~= "Barrio" then
		avisado, quieto = nil, 0
		return
	end
	if avisado ~= j then
		avisado = j
		Buscado.falta(j, 1, "auto")
		Aviso:FireClient(j, "Este es el auto pedido. Llévalo a la bodega y frena ahí.")
	end
	quieto = if (ch.Position - Zona.bodega).Magnitude < 13 * ES and ch.AssemblyLinearVelocity.Magnitude < 5 then quieto + dt else 0
	if quieto < 1 then
		return
	end
	quieto = 0
	quitaPedido()
	local paga = math.floor(azar:NextInteger(170, 260) * Rangos.extra(j, "Robacarros"))
	Datos.suma(j, paga)
	Retos.suma(j, "pedidos")
	Aviso:FireClient(j, `Auto entregado: +${paga}`)
	Rangos.gana(j, "Robacarros", 30)
	if h then
		h.Sit = false
	end
	task.delay(2.5, function()
		local c = m:GetAttribute("Casa")
		if s.Occupant == nil and typeof(c) == "CFrame" then
			ch.Anchored = true
			ch.CFrame = c
		end
	end)
end

function Llamados.sale(j: Player)
	empezo[j], espera[j] = nil, nil
end

function Llamados.inicia()
	casa = Instance.new("Folder")
	casa.Name = "Llamados"
	casa.Parent = Workspace
	bodega()
	golpe()
	task.spawn(function()
		task.wait(3)
		local sig, otro = 0, os.clock() + 8
		while true do
			local ok, e = pcall(function()
				revisaPedido(0.25)
				local ya = os.clock()
				if ya > sig then
					sig = ya + 4
					for id, T in TIPOS do
						if (cuantos[id] or 0) < T.cuantos then
							pone(id)
						end
					end
				end
				-- el pedido cambia cada rato si nadie lo toma
				if ya > otro and not avisado then
					otro = ya + (if pedido then 20 else 150)
					if pedido then
						quitaPedido()
					else
						pide()
					end
				end
			end)
			if not ok then
				warn("Llamados:", e)
			end
			task.wait(0.25)
		end
	end)
end

return Llamados

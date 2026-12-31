--!strict
-- Lo que hace distinto a cada bando: Barrio puede vaciar una caja y llevar el botín a la bodega; Policías puede arrestar
-- a quien traiga botín o estrellas (servidor/Buscado). Nadie muere: a quien arrestan pasa un rato en galeras o paga la fianza. A los civiles no se les toca.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.Compartido.Config)
local Zona = require(ReplicatedStorage.Compartido.Zona)
local Progreso = require(ReplicatedStorage.Compartido.Progreso)
local Datos = require(script.Parent.Datos)
local Rangos = require(script.Parent.Rangos)
local Retos = require(script.Parent.Retos)
local Gancho = require(script.Parent.Gancho)
local Buscado = require(script.Parent.Buscado)
local Aviso: RemoteEvent = ReplicatedStorage.Remotos.Aviso

local R = Config.Robo
local ESTRELLAS_ROBO = 2
local GALERAS, GALERAS_ESTRELLA = 20, 8 -- segundos: lo fijo y lo que suma cada estrella
local DICE = { "¡Deténgase, joven!", "¡Contra la pared!", "¡Hasta aquí llegó!" }
type Pena = { hasta: number, fianza: number }
local Robos = {}
local botin: { [Player]: { cuanto: number, t: number, en: number, golpe: boolean } } = {}
local preso: { [Player]: Pena } = {}
local cerca: { [Player]: number } = {}
local grito: { [Player]: number } = {}
local agarro: { [Player]: Player } = {} -- quién lo tiene pegado
local pendiente: { [number]: Pena } = {} -- quien se fue estando en galeras
local cajaLista = 0
local yaArresto: { [string]: number } = {} -- quién arrestó a quién y cuándo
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
local function lleva(j: Player, a: CFrame)
	local c = j.Character
	if c then
		local h = c:FindFirstChildOfClass("Humanoid")
		if h and h.SeatPart then
			h.Sit = false
			task.wait(0.1)
		end
		c:PivotTo(a)
		Gancho.mueve(j)
	end
end

local function sinBotin(j: Player)
	botin[j] = nil
	Buscado.botin(j, false)
	j:SetAttribute("Botin", nil)
end

function Robos.roba(j: Player)
	if j:GetAttribute("Noqueado") then
		return
	end
	if bando(j) ~= "Barrio" then
		return Aviso:FireClient(j, "Esta caja no es asunto tuyo.")
	end
	if botin[j] or preso[j] then
		return
	end
	local falta = cajaLista - os.clock()
	if falta > 0 then
		return Aviso:FireClient(j, `La caja está vacía. Vuelve en {math.ceil(falta)} s.`)
	end
	cajaLista = os.clock() + R.espera
	local escudo = j.Character and j.Character:FindFirstChildOfClass("ForceField")
	if escudo then
		escudo:Destroy() -- robar quita la protección de quien acaba de aparecer
	end
	local cuanto = math.floor(azar:NextInteger(R.min, R.max) * Rangos.extra(j, "Asaltante"))
	botin[j] = { cuanto = cuanto, t = os.clock(), en = 0, golpe = false }
	Buscado.falta(j, ESTRELLAS_ROBO)
	Buscado.botin(j, true)
	j:SetAttribute("Botin", cuanto)
	Aviso:FireClient(j, `Traes ${cuanto}. Llévalos a la bodega sin que te agarren.`)
	for _, q in Players:GetPlayers() do
		if bando(q) == "Policias" then
			Aviso:FireClient(q, "Robo en Luna Parc: busca a quien trae el botín.")
		end
	end
end

-- el golpe del día (servidor/Llamados pone el lugar). Regresa si se pudo
function Robos.golpe(j: Player): boolean
	if j:GetAttribute("Noqueado") or botin[j] or preso[j] or bando(j) ~= "Barrio" then
		return false
	end
	local escudo = j.Character and j.Character:FindFirstChildOfClass("ForceField")
	if escudo then
		escudo:Destroy()
	end
	local G = Config.Golpe
	local cuanto = math.floor(azar:NextInteger(G.min, G.max) * Rangos.extra(j, "Asaltante"))
	botin[j] = { cuanto = cuanto, t = os.clock(), en = 0, golpe = true }
	Buscado.falta(j, G.estrellas)
	Buscado.botin(j, true)
	j:SetAttribute("Botin", cuanto)
	Aviso:FireAllClients(`¡Dieron el golpe del día! {j.DisplayName} trae ${cuanto}.`)
	return true
end

-- quien es nil cuando arresta una patrulla de la máquina. Sin botín ni estrellas no hay arresto, lo pida quien lo pida.
function Robos.arresta(quien: Player?, j: Player)
	local estrellas = Buscado.nivel(j)
	if preso[j] or (not botin[j] and estrellas < 1) or (quien and (quien == j or bando(quien) ~= "Policias")) then
		return
	end
	local dura, fianza = GALERAS + GALERAS_ESTRELLA * estrellas, R.fianza * math.max(1, estrellas)
	sinBotin(j)
	Buscado.limpia(j)
	Rangos.fama(j, bando(j), -4)
	cerca[j] = nil
	preso[j] = { hasta = os.clock() + dura, fianza = fianza }
	j:SetAttribute("Fianza", fianza) -- antes que Preso: la interfaz se repinta con Preso
	j:SetAttribute("Preso", dura)
	Aviso:FireClient(j, `A galeras {dura} segundos. La fianza cuesta ${fianza}.`)
	task.spawn(lleva, j, Zona.galeras)
	if quien then
		-- arrestar a la misma persona una y otra vez no paga: así no sirve ponerse de acuerdo
		local k = `{quien.UserId}_{j.UserId}`
		if os.clock() - (yaArresto[k] or -1e9) < Config.Puntos.repetido then
			Aviso:FireClient(quien, `Arrestaste a {j.DisplayName}, pero ya te habían pagado por esa persona hace poco.`)
			return
		end
		yaArresto[k] = os.clock()
		-- un rango alto y más estrellas valen más: conviene perseguir a quien ya sabe, no a quien empieza
		local suRango = Rangos.de(j, "Asaltante")
		local extras = math.max(0, estrellas - 1)
		local premio = math.floor(R.premio * Rangos.extra(quien, "Patrullero") * (1 + 0.15 * (suRango - 1)) * (1 + 0.2 * extras))
		Datos.suma(quien, premio)
		Retos.suma(quien, "arrestos")
		Aviso:FireClient(quien, `Arrestaste a {j.DisplayName}: +${premio}`)
		Rangos.gana(quien, "Patrullero", Config.Puntos.arresto + Config.Puntos.arrestoPorRango * (suRango - 1) + 10 * extras)
	end
end

function Robos.libera(j: Player)
	if preso[j] then
		preso[j] = nil
		j:SetAttribute("Preso", nil)
		j:SetAttribute("Fianza", nil)
		lleva(j, Zona.salida)
		Aviso:FireClient(j, "Quedaste libre.")
	end
end

-- se salió por la ventana: aparece lejos de la comandancia y con tres estrellas
local ultimaFuga: { [number]: number } = {}
function Robos.fuga(j: Player)
	if not preso[j] then
		return
	end
	preso[j] = nil
	j:SetAttribute("Preso", nil)
	j:SetAttribute("Fianza", nil)
	local lejos = {}
	for _, p in Zona.entregas :: { Vector3 } do
		if (p - Zona.salida.Position).Magnitude > 80 * Config.E then
			table.insert(lejos, p)
		end
	end
	lleva(j, if #lejos > 0 then CFrame.new(lejos[azar:NextInteger(1, #lejos)] + Vector3.new(0, 4, 0)) else Zona.salida)
	Buscado.falta(j, 3)
	Retos.suma(j, "fugas")
	-- dejarse agarrar a propósito para fugarse no debe ser negocio
	if os.clock() - (ultimaFuga[j.UserId] or -1e9) > 180 then
		ultimaFuga[j.UserId] = os.clock()
		Datos.suma(j, 150)
		Aviso:FireClient(j, "¡Te fugaste! +$150. Te buscan por todos lados.")
		if bando(j) == "Barrio" then
			Rangos.gana(j, "Asaltante", 20)
		end
	else
		Aviso:FireClient(j, "¡Te fugaste otra vez! Te buscan por todos lados.")
	end
end
function Robos.castiga(j: Player, seg: number)
	local pena = preso[j]
	if pena then
		pena.hasta = math.min(pena.hasta + seg, os.clock() + 90)
	end
end

function Robos.fianza(j: Player): (boolean, string?)
	local pena = preso[j]
	if not pena then
		return false, "No estás en galeras."
	end
	if not Datos.cobra(j, pena.fianza) then
		return false, `Te falta dinero: son ${pena.fianza}.`
	end
	Robos.libera(j)
	return true, nil
end

-- al cambiar de bando o irse se pierde el botín; las estrellas y las galeras esperan a que vuelva
function Robos.sale(j: Player)
	sinBotin(j)
	if preso[j] then
		pendiente[j.UserId] = preso[j]
	end
	preso[j] = nil
	cerca[j], grito[j], agarro[j] = nil, nil, nil
	Buscado.sale(j)
	for k, t in yaArresto do
		if os.clock() - t > Config.Puntos.repetido then
			yaArresto[k] = nil
		end
	end
end
-- salir y volver a entrar no quita las galeras
function Robos.entra(j: Player)
	if not j.Parent then
		return -- se fue mientras cargaba: lo pendiente se queda para la próxima
	end
	Buscado.entra(j)
	local pena = pendiente[j.UserId]
	pendiente[j.UserId] = nil
	if pena and pena.hasta > os.clock() then
		preso[j] = pena -- el ciclo lo lleva
		j:SetAttribute("Fianza", pena.fianza)
		j:SetAttribute("Preso", math.ceil(pena.hasta - os.clock()))
	end
end
-- a quien noquean se le cae el botín
function Robos.suelta(j: Player)
	if botin[j] then
		sinBotin(j)
		Aviso:FireClient(j, "Se te cayó el botín.")
	end
end
function Robos.preso(j: Player): boolean
	local pena = pendiente[j.UserId] -- quien acaba de volver y todavía no termina de entrar
	return preso[j] ~= nil or (pena ~= nil and pena.hasta > os.clock())
end

local function enGaleras(j: Player, pena: Pena)
	local ahora = os.clock()
	if ahora > pena.hasta then
		Robos.libera(j)
		return
	end
	local r = raiz(j)
	j:SetAttribute("Preso", math.ceil(pena.hasta - ahora))
	if r and (r.Position - Zona.galeras.Position).Magnitude > 60 then
		lleva(j, Zona.galeras)
	end
end

-- quién alcanza a j: primero una persona; si no, una patrulla de la máquina
local function alcanza(j: Player, r: BasePart): (boolean, Player?)
	-- quien acaba de aparecer trae protección
	if (r.Parent :: Instance):FindFirstChildOfClass("ForceField") then
		return false, nil
	end
	local radio = R.alcance * Config.E
	for _, q in Players:GetPlayers() do
		local p = if q ~= j and bando(q) == "Policias" and not q:GetAttribute("Noqueado") then raiz(q) else nil
		-- con la protección puesta tampoco se arresta
		if p and not (p.Parent :: Instance):FindFirstChildOfClass("ForceField") and (p.Position - r.Position).Magnitude < radio then
			return true, q
		end
	end
	return Buscado.patrullaCerca(j, radio), nil
end

local function revisa(j: Player)
	local pena = preso[j]
	if pena then
		enGaleras(j, pena)
		return
	end
	local b = botin[j]
	if not b and Buscado.nivel(j) < 1 then
		cerca[j] = nil
		return
	end
	local r = raiz(j)
	if not r then
		-- reiniciar el personaje cuando ya lo tenían agarrado no lo salva: aparece en galeras
		local ya, quien = (cerca[j] or 0) >= 0.5, agarro[j]
		cerca[j], agarro[j] = nil, nil
		if ya then
			Robos.arresta(if quien and quien.Parent then quien else nil, j)
		elseif b then
			sinBotin(j) -- suelta el botín, pero no las estrellas
		end
		return
	end
	if b then
		-- hay que quedarse un momento: así la revisión de velocidad alcanza a regresar a quien llegó de un salto
		b.en = if (r.Position - Zona.bodega).Magnitude < R.radio * Config.E then b.en + 0.25 else 0
		if b.en >= 1.25 then
			local cuanto, golpe = b.cuanto, b.golpe
			sinBotin(j)
			Datos.suma(j, cuanto)
			Retos.suma(j, "botines")
			Aviso:FireClient(j, `Entregaste el botín: +${cuanto}`)
			Rangos.gana(j, "Asaltante", Config.Puntos.robo * (if golpe then 2 else 1))
			if golpe then
				Retos.suma(j, "golpes")
			end
			return
		end
	end
	-- con la policía pegada dos segundos seguidos, hay arresto
	local si, quien = alcanza(j, r)
	local t = if si then (cerca[j] or 0) + 0.25 else 0
	cerca[j], agarro[j] = t, quien :: any
	if si and t >= R.agarre then
		Robos.arresta(quien, j)
		return
	end
	local ahora = os.clock()
	if si and t >= 0.5 and ahora - (grito[j] or -1e9) > 5 then
		grito[j] = ahora
		Aviso:FireClient(j, `«{DICE[azar:NextInteger(1, #DICE)]}» Aléjate o te arrestan.`)
	end
	if b and ahora - b.t > R.dura then
		sinBotin(j)
		Aviso:FireClient(j, "Tardaste demasiado: el botín ya no vale.")
	end
end

function Robos.inicia()
	Buscado.inicia()
	local caja = Workspace:FindFirstChild("CajaFuerte", true)
	local pr = caja and caja:FindFirstChildOfClass("ProximityPrompt")
	if caja and caja:IsA("BasePart") and pr then
		pr.Triggered:Connect(function(j)
			local r = raiz(j)
			if r and (r.Position - caja.Position).Magnitude < pr.MaxActivationDistance + 8 then
				Robos.roba(j)
			end
		end)
	end
	task.spawn(function()
		while true do
			task.wait(0.25)
			for _, j in Players:GetPlayers() do
				-- un error con una persona no debe parar la revisión de las demás
				local ok, e = pcall(revisa, j)
				if not ok then
					warn("Robos:", e)
				end
			end
		end
	end)
end

return Robos

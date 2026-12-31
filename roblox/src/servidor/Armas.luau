--!strict
-- Armas de juguete. El teléfono solo pide atacar hacia un lado; alcance, cadencia, vuelo, choque, daño y a quién le toca se calculan aquí.
-- Nadie muere: cada quien trae un Aguante de 0 a 100 aparte de la vida de Roblox. En 0 cae noqueado un momento y se levanta con protección.
-- Entre Barrio y Policías; a los civiles no les pasa nada. El lanzachihuahuas también avienta a quien lo dispara (sirve para saltar).
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.Compartido.Config)
local Buscado = require(script.Parent.Buscado)
local Datos = require(script.Parent.Datos)
local Gancho = require(script.Parent.Gancho)
local Robos = require(script.Parent.Robos)
local Zonas = require(script.Parent.Zonas)
local Remotos = ReplicatedStorage.Remotos
local Remoto: RemoteEvent = Remotos.Arma
local Aviso: RemoteEvent = Remotos.Aviso
local RemotoGancho: RemoteEvent = Remotos.Gancho

local A, E = Config.Lanza, Config.E
local KO, ESCUDO = 3, 8 -- segundos en el piso y de protección al levantarse
local SANA_TRAS, SANA = 4, 16 -- segundos sin golpes para empezar a recuperarse, y cuánto por segundo
local LEJOS = 400 -- studs: más allá no se mandan los efectos

-- Los números son los de la versión de navegador, en metros, con el daño más bajo: noquear toma de 4 a 7 golpes.
-- En la pintura un golpe es una ráfaga de unas 6 bolas; el cargador completo, sin fallar ninguna, apenas noquea.
type Arma = { cadencia: number, cargador: number?, recarga: number? }
type Cuerpo = { cadencia: number, dano: { number }, alcance: number, angulo: number, cuantos: number, plano: number, alto: number }
local PUNO: Cuerpo = { cadencia = 0.3, dano = { 12, 12, 22 }, alcance = 1.9, angulo = 1, cuantos = 1, plano = 2.6, alto = 0.6 }
local BAT: Cuerpo = { cadencia = 0.46, dano = { 16, 16, 28 }, alcance = 2.5, angulo = 1.3, cuantos = 3, plano = 3.8, alto = 1.2 }
local CHANCLA = { cadencia = 0.35, dano = 22, alcance = 26, vel = 25, regresa = 27, radio = 1.2 }
local CONFETI = { cadencia = 0.8, cargador = 6, recarga = 1.9, dano = 24, alcance = 12, angulo = 0.32 } -- cono corto: el de navegador llega más lejos
local PINTURA = { cadencia = 0.085, cargador = 32, recarga = 1.6, dano = 3.2, alcance = 70, abre = 0.02 }
local ARMAS: { [string]: Arma } = {
	puno = { cadencia = PUNO.cadencia },
	bat = { cadencia = BAT.cadencia },
	chancla = { cadencia = CHANCLA.cadencia },
	confeti = { cadencia = CONFETI.cadencia, cargador = CONFETI.cargador, recarga = CONFETI.recarga },
	pintura = { cadencia = PINTURA.cadencia, cargador = PINTURA.cargador, recarga = PINTURA.recarga },
	lanza = { cadencia = A.cadencia, cargador = A.cargador, recarga = A.recarga },
}
local ORDEN: { string } = {}
for id in Config.Armas :: any do
	if ARMAS[id] then
		table.insert(ORDEN, id)
	end
end
table.sort(ORDEN, function(a, b)
	return (Config.Armas :: any)[a].orden < (Config.Armas :: any)[b].orden
end)

type Estado = {
	c: Model?,
	vida: number,
	sano: number, -- desde cuándo se recupera
	ko: number?, -- hasta cuándo está en el piso
	listo: number,
	carga: { [string]: number },
	recarga: { [string]: number },
	combo: number,
	comboT: number,
	chancla: boolean, -- la trae volando
}
type Tiro = { id: number, j: Player, p: Vector3, v: Vector3, t: number }
type Vuelo = { id: number, j: Player, p: Vector3, v: Vector3, t: number, andado: number, vuelve: boolean, toco: { [Player]: boolean } }
type Rafaga = { dir: Vector3, t: number, puntos: { Vector3 } }
local S: { [Player]: Estado } = {}
local T: { Tiro } = {}
local V: { Vuelo } = {}
local R: { [Player]: Rafaga } = {}
local n = 0
local azar = Random.new()
local Armas = {}

local function raiz(j: Player): BasePart?
	local c = j.Character
	local r = c and c:FindFirstChild("HumanoidRootPart")
	local h = c and c:FindFirstChildOfClass("Humanoid")
	return if r and r:IsA("BasePart") and h and h.Health > 0 then r else nil
end
local function sentado(j: Player): boolean
	local c = j.Character
	local h = c and c:FindFirstChildOfClass("Humanoid")
	return h ~= nil and h.SeatPart ~= nil
end
local function bando(j: Player): string
	return if j.Team then j.Team.Name else ""
end
local function plano(v: Vector3): Vector3
	local q = Vector3.new(v.X, 0, v.Z)
	return if q.Magnitude > 0.05 then q.Unit else Vector3.zero
end
local function estado(j: Player): Estado
	local ya = S[j]
	if ya then
		return ya
	end
	local e: Estado = { c = j.Character, vida = 100, sano = 0, ko = nil, listo = 0, carga = {}, recarga = {}, combo = 0, comboT = 0, chancla = false }
	S[j] = e
	j:SetAttribute("Aguante", 100)
	return e
end
local function cercanos(p: Vector3, ...: any)
	for _, j in Players:GetPlayers() do
		local r = raiz(j)
		if r and (r.Position - p).Magnitude < LEJOS then
			Remoto:FireClient(j, ...)
		end
	end
end
-- para los choques con la calle: las personas se revisan aparte
local function soloCalle(): RaycastParams
	local fuera: { Instance } = {}
	for _, j in Players:GetPlayers() do
		if j.Character then
			table.insert(fuera, j.Character)
		end
	end
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = fuera
	return rp
end
local function sueltaGancho(j: Player, c: Model)
	if c:GetAttribute("Ancla") or c:GetAttribute("Ancla2") then
		c:SetAttribute("Ancla", nil)
		c:SetAttribute("Ancla2", nil)
		RemotoGancho:FireClient(j, "suelta")
	end
end

function Armas.sinEscudo(j: Player)
	local c = j.Character
	if c then
		for _, e in c:GetChildren() do
			if e:IsA("ForceField") then
				e:Destroy()
			end
		end
	end
end

function Armas.noqueado(j: Player): boolean
	local e = S[j]
	return e ~= nil and e.ko ~= nil
end

-- ¿el tiro de a le hace algo a b?
function Armas.cuenta(a: Player, b: Player): boolean
	if a == b then
		return true
	end
	if Zonas.paz(a, b) then
		return false
	end
	-- quien acaba de aparecer o de levantarse trae 8 segundos de protección; a quien está en el piso no se le pega
	if Armas.noqueado(b) or (b.Character and b.Character:FindFirstChildOfClass("ForceField")) then
		return false
	end
	local x, y = bando(a), bando(b)
	return (x == "Barrio" and y == "Policias") or (x == "Policias" and y == "Barrio" and b:GetAttribute("Buscado") == true)
end

-- a quiénes les puede pegar a: a pie y que cuenten
local function blancos(a: Player): { { j: Player, r: BasePart } }
	local L = {}
	for _, j in Players:GetPlayers() do
		local r = if j ~= a then raiz(j) else nil
		if r and not sentado(j) and Armas.cuenta(a, j) then
			table.insert(L, { j = j, r = r })
		end
	end
	return L
end

local function empuja(j: Player, v: Vector3)
	-- la física de cada personaje vive en su teléfono: se le manda el empujón y se le da margen a la revisión de velocidad
	Gancho.margen(j, if v.Magnitude > 20 * E then 9 else 3)
	Remoto:FireClient(j, "empuja", v)
end

local function noquea(a: Player, b: Player)
	local e = estado(b)
	e.vida, e.ko = 0, os.clock() + KO
	R[b] = nil
	b:SetAttribute("Aguante", 0)
	b:SetAttribute("Noqueado", true)
	local c = b.Character
	if c then
		sueltaGancho(b, c)
	end
	Remoto:FireClient(b, "noquea", KO)
	local traia = b:GetAttribute("Botin") ~= nil
	Robos.suelta(b)
	-- va después del aviso de Robos, que solo habla del botín
	Aviso:FireClient(b, if traia then `{a.DisplayName} te noqueó y se te cayó el botín.` else `{a.DisplayName} te noqueó.`)
	Aviso:FireClient(a, `Noqueaste a {b.DisplayName}.`)
end

-- ya se revisó con Armas.cuenta que a le puede pegar a b
local function golpe(a: Player, b: Player, dano: number, v: Vector3?)
	if v then
		empuja(b, v)
	end
	if bando(a) == "Barrio" and bando(b) == "Policias" then
		Buscado.falta(a, 1, "empujar") -- ahí mismo se evita sumar varias veces el mismo pleito
	end
	if sentado(b) then
		return -- en un vehículo el empujón cuenta, el golpe no
	end
	local e = estado(b)
	if e.ko then
		return
	end
	e.vida, e.sano = e.vida - dano, os.clock() + SANA_TRAS
	if e.vida <= 0 then
		noquea(a, b)
	else
		b:SetAttribute("Aguante", math.ceil(e.vida))
	end
end

-- ---------- lanzachihuahuas ----------
local function explota(q: Tiro, donde: Vector3)
	Remoto:FireAllClients("explota", q.id, donde)
	for _, j in Players:GetPlayers() do
		local r = raiz(j)
		if not r or not Armas.cuenta(q.j, j) then
			continue
		end
		local d = r.Position - donde
		local radio = (if j == q.j then A.radioPropio else A.radio) * E
		if d.Magnitude < radio then
			-- con raíz: aunque caiga a media distancia el empujón sigue siendo exagerado
			local f = math.sqrt(1 - d.Magnitude / radio)
			local v = plano(d) * A.lejos * f * E + Vector3.new(0, A.alto * f * E, 0)
			if j == q.j then
				empuja(j, v) -- a quien dispara solo lo avienta
			else
				golpe(q.j, j, 8 + 18 * f * f, v)
			end
		end
	end
end
local function sueltaPerro(j: Player, r: BasePart, dir: Vector3)
	n += 1
	-- la velocidad la reporta el teléfono: si no es posible, no se toma en cuenta
	local w = r.AssemblyLinearVelocity
	if not (w.Magnitude <= Config.VelMaxGancho) then
		w = Vector3.zero
	end
	local v = dir * A.vel * E + w * 0.3 + Vector3.new(0, 1.2 * E, 0)
	local q: Tiro = { id = n, j = j, p = r.Position + Vector3.new(0, 1.8, 0) + dir * 2, v = v, t = 0 }
	table.insert(T, q)
	-- sale volando la mascota que trae puesta; sin mascota, el chihuahua de siempre
	Remoto:FireAllClients("sale", q.id, q.p, q.v, j:GetAttribute("Mascota"))
end
local function avanzaPerros(dt: number)
	for i = #T, 1, -1 do
		local q = T[i]
		q.t += dt
		q.v -= Vector3.new(0, A.gravedad * E * dt, 0)
		local paso = q.v * dt
		local rp = RaycastParams.new()
		rp.FilterType = Enum.RaycastFilterType.Exclude
		rp.FilterDescendantsInstances = if q.j.Character then { q.j.Character } else {}
		local r = Workspace:Raycast(q.p, paso, rp)
		q.p += paso
		if r or q.t > 3.5 then
			table.remove(T, i)
			explota(q, if r then r.Position else q.p)
		end
	end
end

-- ---------- puños y bat ----------
local function cuerpo(j: Player, e: Estado, r: BasePart, dir: Vector3, w: Cuerpo)
	local ahora = os.clock()
	e.combo = if ahora < e.comboT then e.combo % 3 + 1 else 1
	e.comboT = ahora + 0.75 + w.cadencia
	local fuerte = e.combo == 3
	if fuerte then
		e.listo += w.cadencia * 0.5
	end
	cercanos(r.Position, "pega", j)
	-- vale hacia donde mira la cámara o hacia donde mira el cuerpo: en el teléfono casi nunca coinciden
	local camara, cara = plano(dir), plano(r.CFrame.LookVector)
	local L = {}
	local rp = soloCalle()
	for _, b in blancos(j) do
		local d = b.r.Position - r.Position
		local lejos = Vector3.new(d.X, 0, d.Z).Magnitude
		if lejos > w.alcance * E + 1 or math.abs(d.Y) > 1.9 * E then
			continue
		end
		local u = plano(d)
		if lejos > 0.7 * E and math.max(u:Dot(camara), u:Dot(cara)) < math.cos(w.angulo) then
			continue
		end
		if not Workspace:Raycast(r.Position, d, rp) then
			table.insert(L, { j = b.j, p = b.r.Position, d = lejos, u = if u.Magnitude > 0 then u else cara })
		end
	end
	table.sort(L, function(a, b)
		return a.d < b.d
	end)
	local f = if fuerte then 1.7 else 1
	for i = 1, math.min(#L, w.cuantos) do
		local b = L[i]
		cercanos(b.p, "golpe", b.p, fuerte)
		golpe(j, b.j, w.dano[e.combo], (b.u * w.plano * f + Vector3.new(0, w.alto * f * f, 0)) * E)
	end
end

-- ---------- chancla que regresa ----------
local function lanzaChancla(j: Player, e: Estado, r: BasePart, dir: Vector3)
	n += 1
	e.chancla = true
	local q: Vuelo = { id = n, j = j, p = r.Position + Vector3.new(0, 1.5, 0), v = dir * CHANCLA.vel * E, t = 0, andado = 0, vuelve = false, toco = {} }
	table.insert(V, q)
	cercanos(q.p, "pega", j)
	Remoto:FireAllClients("chancla", q.id, q.p, q.v, j)
end
local function daVuelta(q: Vuelo)
	q.vuelve, q.toco = true, {} -- de regreso puede volver a pegar
	Remoto:FireAllClients("vuelve", q.id, q.p, CHANCLA.regresa * E)
end
local function avanzaChanclas(dt: number)
	for i = #V, 1, -1 do
		local q = V[i]
		q.t += dt
		local r = raiz(q.j)
		local fin = r == nil or q.t > 5 or Robos.preso(q.j)
		if r and q.vuelve and not fin then
			local d = r.Position - q.p
			fin = d.Magnitude < math.max(1.3 * E, CHANCLA.regresa * E * dt)
			q.v = if d.Magnitude > 0.01 then d.Unit * CHANCLA.regresa * E else q.v
		end
		if fin then
			table.remove(V, i)
			local e = S[q.j]
			if e then
				e.chancla = false
			end
			Remoto:FireAllClients("guarda", q.id)
			continue
		end
		local paso = q.v * dt
		local choca = if q.vuelve then nil else Workspace:Raycast(q.p, paso, soloCalle())
		if choca then
			paso = choca.Position - q.p
		end
		if not Armas.noqueado(q.j) then
			for _, b in blancos(q.j) do
				if q.toco[b.j] then
					continue
				end
				-- el punto del tramo más cercano a la persona, para no brincarla si el servidor va lento
				local d = b.r.Position - q.p
				local k = math.clamp(d:Dot(paso) / math.max(paso:Dot(paso), 1e-6), 0, 1)
				if (d - paso * k).Magnitude < CHANCLA.radio * E then
					q.toco[b.j] = true
					cercanos(b.r.Position, "golpe", b.r.Position, false)
					golpe(q.j, b.j, CHANCLA.dano, plano(q.v) * 4 * E + Vector3.new(0, E, 0))
				end
			end
		end
		q.p += paso
		q.andado += paso.Magnitude
		if not q.vuelve and (choca or q.andado >= CHANCLA.alcance * E) then
			daVuelta(q)
		end
	end
end

-- ---------- cañón de confeti ----------
local function confeti(j: Player, r: BasePart, dir: Vector3)
	local o = r.Position + Vector3.new(0, 1.5, 0)
	local rp = soloCalle()
	cercanos(o, "confeti", j, o, dir)
	for _, b in blancos(j) do
		local d = b.r.Position - o
		local lejos = d.Magnitude
		-- pegado a la persona el cono es tan angosto que no la tocaría: ahí basta con tenerla enfrente
		local abre = if lejos < 1.5 * E then 0.5 else math.cos(CONFETI.angulo)
		if lejos > CONFETI.alcance * E or (lejos > 0.1 and d.Unit:Dot(dir) < abre) or Workspace:Raycast(o, d, rp) then
			continue
		end
		local f = 1 - lejos / (CONFETI.alcance * E)
		cercanos(b.r.Position, "golpe", b.r.Position, true)
		golpe(j, b.j, CONFETI.dano * (0.4 + 0.6 * f), (plano(dir) * (4 + 5 * f) + Vector3.new(0, 2 + 3 * f, 0)) * E)
	end
end

-- ---------- lanzapintura ----------
local function pinta(j: Player, r: BasePart, q: Rafaga)
	local o = r.Position + Vector3.new(0, 1.5, 0)
	local abre = PINTURA.abre * (1 + r.AssemblyLinearVelocity.Magnitude / E * 0.06)
	local dir = (q.dir + azar:NextUnitVector() * azar:NextNumber() * abre).Unit
	local choca = Workspace:Raycast(o, dir * PINTURA.alcance * E, soloCalle())
	local L = if choca then choca.Distance else PINTURA.alcance * E
	local toca: Player? = nil
	for _, b in blancos(j) do
		local d = b.r.Position - o
		local s = d:Dot(dir)
		if s > 0 and s < L then
			local x = d - dir * s
			if Vector3.new(x.X, 0, x.Z).Magnitude < 1.5 + s * 0.01 and math.abs(x.Y) < 3 then
				L, toca = s, b.j
			end
		end
	end
	table.insert(q.puntos, o + dir * L)
	if toca then
		golpe(j, toca, PINTURA.dano, nil) -- sin empujón: tantos seguidos no dejarían moverse
	end
end
-- las bolas se mandan de tres en tres para no llenar la red
local function mandaPuntos(j: Player, q: Rafaga)
	if #q.puntos > 0 then
		local p = q.puntos
		q.puntos = {}
		cercanos(p[1], "pinta", j, p)
	end
end

-- ---------- atacar ----------
local function direccion(d: any): boolean
	return typeof(d) == "Vector3" and math.abs(d.Magnitude - 1) <= 0.05 -- con NaN la comparación da falso
end
local function puede(j: Player): boolean
	return not Armas.noqueado(j) and not Robos.preso(j) and not sentado(j)
end
-- revisa la cadencia y gasta una carga
local function gasta(j: Player, e: Estado, id: string): boolean
	local w, ahora = ARMAS[id], os.clock()
	-- un poco de tolerancia por la red, pero el promedio nunca pasa de la cadencia
	if ahora < e.listo - 0.05 or ahora < (e.recarga[id] or 0) then
		return false
	end
	e.listo = math.max(ahora, e.listo) + w.cadencia
	local cargador, recarga = w.cargador, w.recarga
	if cargador and recarga then
		local k = (e.carga[id] or cargador) - 1
		if k <= 0 then
			k = cargador
			e.recarga[id] = ahora + recarga
			Remoto:FireClient(j, "recarga", recarga)
		end
		e.carga[id] = k
	end
	Armas.sinEscudo(j) -- atacar quita la protección
	return true
end
local function ataca(j: Player, dir: Vector3)
	local id, r = j:GetAttribute("Arma"), raiz(j)
	if type(id) ~= "string" or not ARMAS[id] or not r or not puede(j) then
		return
	end
	local e = estado(j)
	if id == "chancla" and e.chancla then
		return
	end
	if id == "pintura" then
		-- la ráfaga sigue sola hasta que suelte; el teléfono solo va diciendo hacia dónde
		local q: Rafaga = R[j] or { dir = dir, t = 0, puntos = {} }
		q.dir, q.t = dir, os.clock()
		R[j] = q
		if gasta(j, e, id) then
			pinta(j, r, q)
		end
		return
	end
	if not gasta(j, e, id) then
		return
	end
	if id == "puno" then
		cuerpo(j, e, r, dir, PUNO)
	elseif id == "bat" then
		cuerpo(j, e, r, dir, BAT)
	elseif id == "chancla" then
		lanzaChancla(j, e, r, dir)
	elseif id == "confeti" then
		confeti(j, r, dir)
	elseif id == "lanza" then
		sueltaPerro(j, r, dir)
	end
end
local function avanzaRafagas()
	for j, q in R do
		local r = raiz(j)
		if not r or os.clock() - q.t > 0.6 or j:GetAttribute("Arma") ~= "pintura" or not puede(j) then
			mandaPuntos(j, q)
			R[j] = nil
			continue
		end
		if gasta(j, estado(j), "pintura") then
			pinta(j, r, q)
		end
		if #q.puntos >= 3 then
			mandaPuntos(j, q)
		end
	end
end

-- ---------- tenerlas y elegirlas ----------
function Armas.tiene(j: Player, id: string): boolean
	local p = Datos.de(j)
	return id == "puno" or (id == "lanza" and Config.LANZA_PRESTADO) or (p ~= nil and p.habil["arma_" .. id] == true)
end
local function pon(j: Player, id: string?)
	local e = estado(j)
	e.listo = math.max(e.listo, os.clock() + 0.15)
	j:SetAttribute("Arma", id)
end

-- cual: el id de un arma (si ya la trae en la mano, la guarda) o "sigue" para pasar a la siguiente que tenga
function Armas.saca(j: Player, cual: any): (boolean, string?)
	if not Datos.de(j) then
		return false, "Todavía se está cargando tu partida."
	end
	local trae = j:GetAttribute("Arma")
	if type(cual) == "string" and cual ~= "sigue" then
		local c = (Config.Armas :: any)[cual]
		if not c or not ARMAS[cual] then
			return false, "Esa arma no existe."
		end
		if not Armas.tiene(j, cual) then
			local t = `{c.nombre}: cómprala en Habilidades por ${c.precio}.`
			Aviso:FireClient(j, t)
			return false, t
		end
		pon(j, if trae == cual then nil else cual)
		return true, nil
	end
	local nueva: string? = nil
	local i = if type(trae) == "string" then table.find(ORDEN, trae) or 0 else 0
	for k = i + 1, #ORDEN do
		if Armas.tiene(j, ORDEN[k]) then
			nueva = ORDEN[k]
			break
		end
	end
	pon(j, nueva)
	Aviso:FireClient(j, if nueva then (Config.Armas :: any)[nueva].nombre else "Sin arma")
	return true, nil
end

function Armas.compra(j: Player, id: any): (boolean, string?)
	local p = Datos.de(j)
	local c = type(id) == "string" and (Config.Armas :: any)[id]
	if not p or not c or not ARMAS[id] then
		return false, "Eso no se vende."
	end
	if Armas.tiene(j, id) then
		return false, "Ya la tienes."
	end
	if not Datos.cobra(j, c.precio) then
		return false, `Te faltan ${c.precio - p.dinero}.`
	end
	p.habil["arma_" .. id] = true
	Datos.publica(j)
	pon(j, id)
	return true, nil
end

function Armas.sale(j: Player)
	S[j], R[j] = nil, nil
end

-- recuperarse, levantarse y empezar de cero con cada personaje nuevo
local function cuida(dt: number)
	local ahora = os.clock()
	for j, e in S do
		if not j.Parent then
			S[j] = nil
			continue
		end
		if e.c ~= j.Character then
			e.c, e.vida, e.ko, e.combo = j.Character, 100, nil, 0
			j:SetAttribute("Noqueado", nil)
		end
		local ko = e.ko
		if ko then
			local c = j.Character
			if ahora >= ko then
				e.ko, e.vida = nil, 100
				if c and raiz(j) then
					local f = Instance.new("ForceField")
					f.Parent = c
					Debris:AddItem(f, ESCUDO)
				end
				j:SetAttribute("Noqueado", nil)
				Remoto:FireClient(j, "levanta")
			elseif c then
				-- en el piso no se usa el gancho ni se sube a nada
				sueltaGancho(j, c)
				local h = c:FindFirstChildOfClass("Humanoid")
				if h and h.SeatPart then
					h.Sit = false
				end
			end
		elseif e.vida < 100 and ahora >= e.sano then
			e.vida = math.min(100, e.vida + SANA * dt)
		end
		j:SetAttribute("Aguante", math.ceil(math.max(0, e.vida)))
	end
end

function Armas.inicia()
	Players.PlayerAdded:Connect(function(j)
		estado(j)
	end)
	for _, j in Players:GetPlayers() do
		estado(j)
	end
	Remoto.OnServerEvent:Connect(function(j, que, dir)
		if que == "dispara" and direccion(dir) then
			ataca(j, dir)
		elseif que == "mira" and direccion(dir) then
			local q = R[j]
			if q then
				q.dir, q.t = dir, os.clock()
			end
		elseif que == "suelta" then
			local q = R[j]
			if q then
				R[j] = nil
				mandaPuntos(j, q)
			end
		end
	end)
	local junta = 0
	RunService.Heartbeat:Connect(function(dt)
		avanzaPerros(dt)
		avanzaChanclas(dt)
		avanzaRafagas()
		junta += dt
		if junta >= 0.1 then
			cuida(junta)
			junta = 0
		end
	end)
end

return Armas

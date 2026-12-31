--!strict
-- Arranque del servidor: todo lo que da dinero, cosas o bando se decide aquí
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Compartido = ReplicatedStorage.Compartido
local Remotos = ReplicatedStorage.Remotos
local Config = require(Compartido.Config)
local M = script.Parent.Modulos
local Datos = require(M.Datos)
local Cajas = require(M.Cajas)
local Gancho = require(M.Gancho)
local Encargos = require(M.Encargos)
local Bandos = require(M.Bandos)
local Vehiculos = require(M.Vehiculos)
local Robos = require(M.Robos)
local Armas = require(M.Armas)
local Trafico = require(M.Trafico)
local Carreras = require(M.Carreras)
local Retos = require(M.Retos)
local Zonas = require(M.Zonas)
local Buscado = require(M.Buscado)
local Gente = require(M.Gente)
local Taxi = require(M.Taxi)
local Fuga = require(M.Fuga)
local Cubos = require(M.Cubos)
local Llamados = require(M.Llamados)

Players.CharacterAutoLoads = false
Datos.inicia()
Gancho.inicia()
Encargos.inicia()
Vehiculos.inicia()
Robos.inicia()
Armas.inicia()
Trafico.inicia()
Carreras.inicia()
Retos.inicia()
Zonas.inicia()
Gente.inicia()
Taxi.inicia()
Fuga.inicia()
Cubos.inicia()
Llamados.inicia()
game:GetService("Workspace"):SetAttribute("InicioDia", game:GetService("Workspace"):GetServerTimeNow()) -- cliente/Ambiente mueve el sol con esto

-- carga el personaje y, si un rival está cerca de su aparición, lo pone en otra parte
local function aparece(j: Player)
	j:LoadCharacterAsync()
	local a, c = Zonas.lugar(j), j.Character
	if a and c and c.Parent and not Robos.preso(j) then
		c:PivotTo(a)
		Gancho.mueve(j)
	end
end

local function personaje(j: Player, c: Model)
	Gancho.mueve(j)
	local h = c:WaitForChild("Humanoid", 10)
	if not h or not h:IsA("Humanoid") then
		return
	end
	h.WalkSpeed = Config.Camina
	h.UseJumpPower = false
	h.JumpHeight = 5
	h.Died:Connect(function()
		task.wait(5)
		-- si mientras tanto ya reapareció (por cambiar de bando), no se carga otra vez
		if j.Parent and j.Character == c then
			aparece(j)
		end
	end)
	task.delay(0.7, Gancho.mueve, j) -- ya en su lugar de aparición
end

local function entra(j: Player)
	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	local d = Instance.new("IntValue")
	d.Name = "Dinero"
	d.Parent = ls
	local n = Instance.new("IntValue")
	n.Name = "Nivel"
	n.Parent = ls
	local r = Instance.new("StringValue")
	r.Name = "Rango"
	r.Parent = ls
	ls.Parent = j
	local ok, por = Datos.carga(j)
	if not ok then
		Datos.olvida(j)
		if j.Parent then
			j:Kick(por or "No se pudo cargar tu partida.")
		end
		return
	end
	Gancho.entra(j)
	local p = Datos.de(j)
	Bandos.pon(j, if p and (Config.Bandos :: any)[p.bando] then p.bando else "Civiles")
	Datos.publica(j)
	j.CharacterAdded:Connect(function(c)
		personaje(j, c)
	end)
	aparece(j)
	Robos.entra(j)
end

Players.PlayerAdded:Connect(entra)
for _, j in Players:GetPlayers() do
	task.spawn(entra, j)
end
Players.PlayerRemoving:Connect(function(j)
	Gancho.sale(j)
	Encargos.sale(j)
	Cajas.olvida(j)
	Robos.sale(j)
	Armas.sale(j)
	Carreras.sale(j)
	Zonas.sale(j)
	Taxi.sale(j)
	Fuga.sale(j)
	Llamados.sale(j)
	Datos.guarda(j, true)
	Datos.olvida(j)
end)

local pide: RemoteFunction = Remotos.Pide
local veces: { [Player]: { n: number, t: number } } = {}
Players.PlayerRemoving:Connect(function(j)
	veces[j] = nil
end)
local HACE: { [string]: (Player, any, any) -> (boolean, any) } = {
	abre = Cajas.abre,
	pon = Cajas.pon,
	fianza = Robos.fianza,
	arma = Armas.saca,
	compraArma = Armas.compra,
	bando = function(j, cual)
		if Robos.preso(j) then
			return false, "Primero sal de galeras."
		end
		if Buscado.nivel(j) > 0 then
			return false, "Con estrellas no puedes cambiar de bando."
		end
		local ok, e = Bandos.cambia(j, cual)
		if ok then
			Robos.sale(j)
			Encargos.sale(j)
			Taxi.sale(j)
			Datos.publica(j) -- el rango que se ve es el de la chamba del bando nuevo
			aparece(j)
		end
		return ok, e
	end,
	tutorial = Zonas.salta,
	retos = function(j)
		return Datos.de(j) ~= nil, Retos.de(j)
	end,
	mio = function(j)
		local p = Datos.de(j)
		return p ~= nil, if p then { tiene = p.tiene, puesto = p.puesto, habil = p.habil } else nil
	end,
	mejora = function(j, k)
		local p = Datos.de(j)
		local M = type(k) == "string" and (Config.Mejoras :: any)[k]
		if not p or not M then
			return false, "Eso no se vende."
		end
		local n = p.mejoras[k] or 0
		local precio = Config.Turbo.precios[n + 1]
		if not precio then
			return false, "Ya está al máximo."
		end
		if not Datos.cobra(j, precio) then
			return false, `Te faltan ${precio - p.dinero}.`
		end
		p.mejoras[k] = n + 1
		Datos.publica(j)
		return true, nil
	end,
	compra = function(j, k)
		local h = type(k) == "string" and (Config.Habil :: any)[k]
		local p = Datos.de(j)
		if not h or not p then
			return false, "Eso no se vende."
		end
		if p.habil[k] then
			return false, "Ya es tuyo."
		end
		if h.pide and not p.habil[h.pide] and not (h.pide == "gancho" and Config.GANCHO_PRESTADO) then
			return false, "Primero consigue el gancho."
		end
		if (j:GetAttribute("Nivel") or 1) < h.nivel then
			return false, `Se abre en el nivel {h.nivel} de ciudad.`
		end
		if not Datos.cobra(j, h.precio) then
			return false, `Te faltan ${h.precio - p.dinero}.`
		end
		p.habil[k] = true
		Datos.publica(j)
		return true, nil
	end,
}
pide.OnServerInvoke = function(j: Player, que: any, a: any, b: any)
	local k = veces[j] or { n = 0, t = os.clock() }
	veces[j] = k
	if os.clock() - k.t > 1 then
		k.n, k.t = 0, os.clock()
	end
	k.n += 1
	local f = type(que) == "string" and HACE[que]
	if k.n > 10 or not f then
		return false, "Más despacio."
	end
	return f(j, a, b)
end

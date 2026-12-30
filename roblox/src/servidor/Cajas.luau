--!strict
-- El sorteo pasa aquí, en el servidor. El teléfono solo dice qué caja y cuántas quiere abrir.
-- Se pagan con dinero que se gana jugando. Si algún día ese dinero se pudiera comprar con Robux, antes hay que revisar
-- PolicyService (ArePaidRandomItemsRestricted) por cada persona.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Compartido.Config)
local Catalogo = require(ReplicatedStorage.Compartido.Catalogo)
local Datos = require(script.Parent.Datos)

local Cajas = {}
local azar = Random.new()
local ultima: { [Player]: number } = {}

function Cajas.sortea(tipo: string): any
	local L = Catalogo.Listas[tipo][Catalogo.rarezaDe(azar:NextInteger(1, 10000))]
	return L[azar:NextInteger(1, #L)]
end

function Cajas.abre(j: Player, tipo: any, n: any): (boolean, any)
	if type(tipo) ~= "string" or not Catalogo.Listas[tipo] or type(n) ~= "number" or not table.find(Config.Caja.porVez, n) then
		return false, "Esa caja no existe."
	end
	local p = Datos.de(j)
	if not p then
		return false, "Todavía se está cargando tu partida."
	end
	if os.clock() - (ultima[j] or 0) < 0.4 then
		return false, "Espera un momento."
	end
	ultima[j] = os.clock()
	if not Datos.cobra(j, Config.Caja.precio * n) then
		return false, `Te faltan ${Config.Caja.precio * n - p.dinero}.`
	end
	local sale, regresa = {}, 0
	for i = 1, n do
		local c = Cajas.sortea(tipo)
		local rep = p.tiene[c.id] == true
		p.tiene[c.id] = true
		p.cajas += 1
		if rep then
			regresa += Catalogo.Rarezas[c.rareza].regresa
		end
		sale[i] = { id = c.id, repetida = rep }
	end
	Datos.suma(j, regresa)
	return true, { sale = sale, regresa = regresa, tiene = p.tiene, puesto = p.puesto }
end

function Cajas.pon(j: Player, id: any): (boolean, any)
	local p = Datos.de(j)
	local c = type(id) == "string" and Catalogo.Cosas[id]
	if not p or not c or not p.tiene[id] then
		return false, "Eso todavía no es tuyo."
	end
	p.puesto[c.tipo] = if p.puesto[c.tipo] == id then nil :: any else id
	Datos.publica(j)
	return true, { tiene = p.tiene, puesto = p.puesto }
end

function Cajas.olvida(j: Player)
	ultima[j] = nil
end

return Cajas

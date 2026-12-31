--!strict
-- Reparte puntos de ciudad y de chamba. Cada bando tiene por ahora una chamba: Repartidor, Asaltante o Patrullero.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Compartido.Config)
local Progreso = require(ReplicatedStorage.Compartido.Progreso)
local Datos = require(script.Parent.Datos)
local Aviso: RemoteEvent = ReplicatedStorage.Remotos.Aviso

local Rangos = {}

function Rangos.de(j: Player, chamba: string): number
	local p = Datos.de(j)
	return if p then Progreso.rango(p.rangos[chamba] or 0) else 1
end

-- cuánto se le paga de más por su rango en la chamba y por la fama de su bando
function Rangos.extra(j: Player, chamba: string): number
	local p, C, F = Datos.de(j), (Config.Chambas :: any)[chamba], Config.Fama
	local fama = if p and C then p.fama[C.bando] or 0 else 0
	return Progreso.extra(Rangos.de(j, chamba)) * (1 + F.paga * math.floor(fama / F.porCada))
end

-- la fama también baja: con abusos, arrestos o estrellas
function Rangos.fama(j: Player, bando: string, cuanto: number)
	local p = Datos.de(j)
	if p and (Config.Bandos :: any)[bando] and cuanto == cuanto then
		p.fama[bando] = math.clamp((p.fama[bando] or 0) + cuanto, 0, 100)
		Datos.publica(j)
	end
end

function Rangos.gana(j: Player, chamba: string, cuanto: number)
	local p = Datos.de(j)
	local C = (Config.Chambas :: any)[chamba]
	if not p or not C or cuanto ~= cuanto or cuanto <= 0 then
		return
	end
	cuanto = math.floor(math.min(cuanto, 200))
	local n0, r0 = Progreso.nivel(p.puntos), Rangos.de(j, chamba)
	p.puntos = math.min(p.puntos + cuanto, 1e9)
	p.rangos[chamba] = math.min((p.rangos[chamba] or 0) + cuanto, 1e9)
	p.fama[C.bando] = math.clamp((p.fama[C.bando] or 0) + cuanto * Config.Fama.sube, 0, 100)
	Datos.publica(j)
	local n1, r1 = Progreso.nivel(p.puntos), Rangos.de(j, chamba)
	if r1 > r0 then
		Aviso:FireClient(j, `{C.nombre}: subiste a {C.rangos[r1]}. Ahora te pagan {math.floor((Progreso.extra(r1) - 1) * 100 + 0.5)} % más.`)
	elseif n1 > n0 then
		Aviso:FireClient(j, `Nivel de ciudad {n1}`)
	end
end

return Rangos

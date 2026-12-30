--!strict
-- Nivel de ciudad (1 a 100) y rango por chamba (1 a 5). Solo hace cuentas: los puntos los da y los guarda el servidor.
local Config = require(script.Parent.Config)
local P = Config.Progreso
local Progreso = {}

-- puntos totales que pide cada nivel
function Progreso.pide(nivel: number): number
	return math.floor(P.base * (nivel - 1) ^ P.curva)
end

function Progreso.nivel(puntos: number): number
	local n = math.clamp(math.floor((math.max(puntos, 0) / P.base) ^ (1 / P.curva)) + 1, 1, P.nivelMax)
	-- la raíz puede quedar corta o larga por redondeo
	while n < P.nivelMax and puntos >= Progreso.pide(n + 1) do
		n += 1
	end
	while n > 1 and puntos < Progreso.pide(n) do
		n -= 1
	end
	return n
end

function Progreso.rango(puntos: number): number
	local r = 1
	for i, falta in P.rangos do
		if puntos >= falta then
			r = i
		end
	end
	return r
end

-- cuánto más paga una chamba con ese rango
function Progreso.extra(rango: number): number
	return 1 + P.porRango * (rango - 1)
end

return Progreso

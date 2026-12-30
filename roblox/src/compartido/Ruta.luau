--!strict
-- Un recorrido de puntos: dónde está y hacia dónde ve quien lleva recorridos s studs
export type Ruta = { p: { Vector3 }, ac: { number }, largo: number }
local Ruta = {}

function Ruta.nueva(p: { Vector3 }): Ruta
	local ac, l = { 0 }, 0
	for i = 1, #p - 1 do
		l += (p[i + 1] - p[i]).Magnitude
		ac[i + 1] = l
	end
	return { p = p, ac = ac, largo = l }
end

function Ruta.en(r: Ruta, s: number): (Vector3, Vector3)
	s = math.clamp(s, 0, r.largo - 0.01)
	local a, b = 1, #r.ac
	while b - a > 1 do
		local m = (a + b) // 2
		if r.ac[m] <= s then
			a = m
		else
			b = m
		end
	end
	local p, q = r.p[a], r.p[a + 1]
	local d = q - p
	return p + d * ((s - r.ac[a]) / math.max(d.Magnitude, 1e-3)), if d.Magnitude > 1e-3 then d.Unit else Vector3.zAxis
end

return Ruta

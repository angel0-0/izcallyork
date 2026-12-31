--!strict
-- Los tres bandos: cupos por servidor y espera para cambiar
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Teams = game:GetService("Teams")
local Config = require(ReplicatedStorage.Compartido.Config)
local Datos = require(script.Parent.Datos)

local Bandos = {}
local cambio: { [number]: number } = {} -- por UserId: salir y volver a entrar no quita la espera

function Bandos.pon(j: Player, cual: string)
	local t = Teams:FindFirstChild(cual)
	if t and t:IsA("Team") then
		j.Neutral = false
		j.Team = t
	end
end

function Bandos.cambia(j: Player, cual: any): (boolean, string?)
	local b = type(cual) == "string" and (Config.Bandos :: any)[cual]
	local p, t = Datos.de(j), type(cual) == "string" and Teams:FindFirstChild(cual)
	if not b or not p or not t or not t:IsA("Team") then
		return false, "Ese bando no existe."
	end
	if j.Team == t then
		return false, "Ya estás ahí."
	end
	local falta = Config.CAMBIO_BANDO - (os.clock() - (cambio[j.UserId] or -1e9))
	if falta > 0 then
		return false, `Puedes cambiar en {math.ceil(falta / 60)} min.`
	end
	local n = #Players:GetPlayers()
	if b.cupo and n >= 5 and #t:GetPlayers() + 1 > math.ceil(n * b.cupo) then
		return false, "Ese bando está lleno."
	end
	cambio[j.UserId] = os.clock()
	p.bando = cual
	Bandos.pon(j, cual)
	return true, nil
end

return Bandos

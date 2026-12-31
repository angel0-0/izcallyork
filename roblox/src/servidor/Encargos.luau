--!strict
-- Primer trabajo: llevar un paquete. El servidor elige a dónde, mide la distancia y el tiempo, y paga.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Config = require(ReplicatedStorage.Compartido.Config)
local Zona = require(ReplicatedStorage.Compartido.Zona)
local Progreso = require(ReplicatedStorage.Compartido.Progreso)
local Datos = require(script.Parent.Datos)
local Rangos = require(script.Parent.Rangos)
local Aviso: RemoteEvent = ReplicatedStorage.Remotos.Aviso

type Viaje = { a: Vector3, t: number, m: number, en: number, chamba: string, por: number }
local V: { [Player]: Viaje } = {}
local azar = Random.new()
local Encargos = {}

local function quita(j: Player)
	V[j] = nil
	j:SetAttribute("Destino", nil)
end

-- chamba: Repartidor, o Contrabandista si la caja sale de la bodega (paga más)
function Encargos.toma(j: Player, chamba: string?, por: number?): boolean?
	local c = j.Character
	local r = c and c:FindFirstChild("HumanoidRootPart")
	if not r or not r:IsA("BasePart") or not Datos.de(j) then
		return nil
	end
	if V[j] then
		quita(j)
		Aviso:FireClient(j, "Dejaste el paquete.")
		return nil
	end
	if j:GetAttribute("Carrera") ~= nil then
		Aviso:FireClient(j, "Primero termina la contrarreloj.")
		return nil
	end
	if j:GetAttribute("Pasaje") then
		Aviso:FireClient(j, "Primero deja a tu pasaje.")
		return nil
	end
	local lejos = {}
	for _, p in Zona.entregas do
		if (p - r.Position).Magnitude > 60 * Config.E then
			table.insert(lejos, p)
		end
	end
	if #lejos == 0 then
		return nil
	end
	local a = lejos[azar:NextInteger(1, #lejos)]
	local m = (a - r.Position).Magnitude / Config.E
	V[j] = { a = a, t = os.clock(), m = m, en = 0, chamba = chamba or "Repartidor", por = por or 1 }
	j:SetAttribute("Destino", a)
	Aviso:FireClient(j, `{if chamba then "Lleva la caja sin que te vean" else "Lleva el paquete"}: {math.floor(m)} m`)
	return true
end

function Encargos.sale(j: Player)
	quita(j)
end

function Encargos.inicia()
	for _, o in workspace:GetDescendants() do
		if o:IsA("ProximityPrompt") and o.Name == "TomarPaquete" then
			o.Triggered:Connect(function(j)
				local c, p = j.Character, o.Parent
				local r = c and c:FindFirstChild("HumanoidRootPart")
				-- el aviso de cercanía lo dispara el teléfono: se vuelve a medir aquí
				if r and r:IsA("BasePart") and p and p:IsA("BasePart") and (r.Position - p.Position).Magnitude < o.MaxActivationDistance + 8 then
					Encargos.toma(j)
				end
			end)
		end
	end
	task.spawn(function()
		while true do
			task.wait(0.25)
			for j, v in V do
				local c = j.Character
				local r = c and c:FindFirstChild("HumanoidRootPart")
				if r and r:IsA("BasePart") then
					local d = r.Position - v.a
					-- se queda un segundo ahí, para que la revisión de velocidad alcance a regresar a quien llegó de un salto
					v.en = if Vector3.new(d.X, d.Y * 0.4, d.Z).Magnitude < Config.Encargo.radio then v.en + 0.25 else 0
					if v.en >= 1.25 then
						local seg = os.clock() - v.t - 1
						quita(j)
						if v.m / math.max(seg, 0.1) > Config.Encargo.velMax then
							continue -- llegó más rápido de lo que se puede: no se paga
						end
						local bono = math.clamp(1.5 - seg / (v.m / 6), 0, 0.6)
						local paga = math.floor((Config.Encargo.base + v.m * Config.Encargo.porMetro) * (1 + bono) * Rangos.extra(j, v.chamba) * v.por)
						local p = Datos.de(j)
						if p then
							p.encargos += 1
						end
						Datos.suma(j, paga)
						Aviso:FireClient(j, `Entregado: +${paga}`)
						Rangos.gana(j, v.chamba, Config.Puntos.encargoBase + v.m * Config.Puntos.encargoPorMetro)
					end
				end
			end
		end
	end)
	Players.PlayerRemoving:Connect(quita)
end

return Encargos

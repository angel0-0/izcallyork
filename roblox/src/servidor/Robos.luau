--!strict
-- Lo que hace distinto a cada bando: Barrio puede vaciar una caja y llevar el botín a la bodega; Policías puede arrestar
-- a quien traiga botín. Nadie muere: a quien arrestan pasa un rato en galeras o paga la fianza. A los civiles no se les toca.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.Compartido.Config)
local Zona = require(ReplicatedStorage.Compartido.Zona)
local Datos = require(script.Parent.Datos)
local Gancho = require(script.Parent.Gancho)
local Aviso: RemoteEvent = ReplicatedStorage.Remotos.Aviso

local R = Config.Robo
local Robos = {}
local botin: { [Player]: { cuanto: number, t: number } } = {}
local preso: { [Player]: number } = {}
local cerca: { [Player]: number } = {}
local cajaLista = 0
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
	j:SetAttribute("Buscado", nil)
	j:SetAttribute("Botin", nil)
end

function Robos.roba(j: Player)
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
	local cuanto = azar:NextInteger(R.min, R.max)
	botin[j] = { cuanto = cuanto, t = os.clock() }
	j:SetAttribute("Buscado", true)
	j:SetAttribute("Botin", cuanto)
	Aviso:FireClient(j, `Traes ${cuanto}. Llévalos a la bodega sin que te agarren.`)
	for _, q in Players:GetPlayers() do
		if bando(q) == "Policias" then
			Aviso:FireClient(q, "Robo en Luna Parc: busca a quien trae el botín.")
		end
	end
end

function Robos.arresta(quien: Player?, j: Player)
	local b = botin[j]
	if not b then
		return
	end
	sinBotin(j)
	preso[j] = os.clock() + R.galeras
	j:SetAttribute("Preso", R.galeras)
	lleva(j, Zona.galeras)
	Aviso:FireClient(j, `A galeras {R.galeras} segundos. La fianza cuesta ${R.fianza}.`)
	if quien then
		Datos.suma(quien, R.premio)
		Aviso:FireClient(quien, `Arrestaste a {j.DisplayName}: +${R.premio}`)
	end
end

function Robos.libera(j: Player)
	if preso[j] then
		preso[j] = nil
		j:SetAttribute("Preso", nil)
		lleva(j, Zona.salida)
		Aviso:FireClient(j, "Quedaste libre.")
	end
end

function Robos.fianza(j: Player): (boolean, string?)
	if not preso[j] then
		return false, "No estás en galeras."
	end
	if not Datos.cobra(j, R.fianza) then
		return false, `Te falta dinero: son ${R.fianza}.`
	end
	Robos.libera(j)
	return true, nil
end

-- al cambiar de bando o irse se pierde el botín
function Robos.sale(j: Player)
	sinBotin(j)
	preso[j] = nil
	cerca[j] = nil
end
function Robos.preso(j: Player): boolean
	return preso[j] ~= nil
end

function Robos.inicia()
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
			local ahora = os.clock()
			for j, hasta in preso do
				if ahora > hasta then
					Robos.libera(j)
				else
					local r = raiz(j)
					j:SetAttribute("Preso", math.ceil(hasta - ahora))
					if r and (r.Position - Zona.galeras.Position).Magnitude > 60 then
						lleva(j, Zona.galeras)
					end
				end
			end
			for j, b in botin do
				local r = raiz(j)
				if not r then
					sinBotin(j) -- noqueado: suelta el botín
					continue
				end
				if (r.Position - Zona.bodega).Magnitude < R.radio * Config.E then
					local cuanto = b.cuanto
					sinBotin(j)
					Datos.suma(j, cuanto)
					Aviso:FireClient(j, `Entregaste el botín: +${cuanto}`)
					continue
				end
				-- un policía pegado dos segundos seguidos lo arresta
				local agarra: Player? = nil
				for _, q in Players:GetPlayers() do
					local p = bando(q) == "Policias" and raiz(q)
					if p and (p.Position - r.Position).Magnitude < R.alcance * Config.E then
						agarra = q
						break
					end
				end
				cerca[j] = if agarra then (cerca[j] or 0) + 0.25 else 0
				if agarra and cerca[j] >= R.agarre then
					cerca[j] = 0
					Robos.arresta(agarra, j)
				elseif ahora - b.t > R.dura then
					sinBotin(j)
					Aviso:FireClient(j, "Tardaste demasiado: el botín ya no vale.")
				end
			end
		end
	end)
end

return Robos

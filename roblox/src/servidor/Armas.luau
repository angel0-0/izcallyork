--!strict
-- Lanzachihuahuas. El teléfono solo pide disparar hacia un lado; el vuelo, el choque y a quién empuja se calculan aquí.
-- No quita vida: avienta. Entre Barrio y Policías empuja; a los civiles no les hace nada; a quien dispara también lo avienta (sirve para saltar).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.Compartido.Config)
local Gancho = require(script.Parent.Gancho)
local Robos = require(script.Parent.Robos)
local Remoto: RemoteEvent = ReplicatedStorage.Remotos.Arma

local A = Config.Lanza
type Tiro = { id: number, j: Player, p: Vector3, v: Vector3, t: number }
local T: { Tiro } = {}
local listo: { [Player]: number } = {}
local carga: { [Player]: number } = {}
local n = 0
local Armas = {}

local function raiz(j: Player): BasePart?
	local c = j.Character
	local r = c and c:FindFirstChild("HumanoidRootPart")
	local h = c and c:FindFirstChildOfClass("Humanoid")
	return if r and r:IsA("BasePart") and h and h.Health > 0 then r else nil
end
local function bando(j: Player): string
	return if j.Team then j.Team.Name else ""
end

function Armas.sinEscudo(j: Player)
	local e = j.Character and j.Character:FindFirstChildOfClass("ForceField")
	if e then
		e:Destroy()
	end
end

-- ¿el tiro de a mueve a b?
function Armas.cuenta(a: Player, b: Player): boolean
	if a == b then
		return true
	end
	-- quien acaba de aparecer trae 8 segundos de protección (el escudo de las apariciones)
	if b.Character and b.Character:FindFirstChildOfClass("ForceField") then
		return false
	end
	local x, y = bando(a), bando(b)
	return (x == "Barrio" and y == "Policias") or (x == "Policias" and y == "Barrio" and b:GetAttribute("Buscado") == true)
end

local function explota(q: Tiro, donde: Vector3)
	Remoto:FireAllClients("explota", q.id, donde)
	for _, j in Players:GetPlayers() do
		local r = raiz(j)
		if not r or not Armas.cuenta(q.j, j) then
			continue
		end
		local d = r.Position - donde
		local radio = (if j == q.j then A.radioPropio else A.radio) * Config.E
		if d.Magnitude < radio then
			local f = 1 - d.Magnitude / radio
			local plano = Vector3.new(d.X, 0, d.Z)
			plano = if plano.Magnitude > 0.1 then plano.Unit else Vector3.zero
			-- la física de cada personaje vive en su teléfono: se le manda el empujón y se le da margen a la revisión de velocidad
			Gancho.margen(j, 3)
			Remoto:FireClient(j, "empuja", plano * 9 * f * Config.E + Vector3.new(0, 20 * f * Config.E, 0))
		end
	end
end

local function dispara(j: Player, dir: any)
	local r = raiz(j)
	if not r or typeof(dir) ~= "Vector3" or dir.X ~= dir.X or math.abs(dir.Magnitude - 1) > 0.05 or j:GetAttribute("Arma") ~= "lanza" or Robos.preso(j) then
		return
	end
	local h = (r.Parent :: Model):FindFirstChildOfClass("Humanoid")
	local ahora = os.clock()
	if (h and h.SeatPart) or ahora < (listo[j] or 0) then
		return
	end
	carga[j] = (carga[j] or A.cargador) - 1
	if carga[j] <= 0 then
		carga[j] = A.cargador
		listo[j] = ahora + A.recarga
	else
		listo[j] = ahora + A.cadencia
	end
	Armas.sinEscudo(j) -- atacar quita la protección
	n += 1
	local v = dir * A.vel * Config.E + r.AssemblyLinearVelocity * 0.3 + Vector3.new(0, 1.2 * Config.E, 0)
	local q: Tiro = { id = n, j = j, p = r.Position + Vector3.new(0, 1.8, 0) + dir * 2, v = v, t = 0 }
	table.insert(T, q)
	-- sale volando la mascota que trae puesta; sin mascota, el chihuahua de siempre
	Remoto:FireAllClients("sale", q.id, q.p, q.v, j:GetAttribute("Mascota"))
end

function Armas.saca(j: Player): (boolean, string?)
	if not Config.LANZA_PRESTADO then
		return false, "Todavía no lo tienes."
	end
	j:SetAttribute("Arma", if j:GetAttribute("Arma") == "lanza" then nil else "lanza")
	return true, nil
end

function Armas.sale(j: Player)
	listo[j], carga[j] = nil, nil
end

function Armas.inicia()
	Remoto.OnServerEvent:Connect(function(j, que, dir)
		if que == "dispara" then
			dispara(j, dir)
		end
	end)
	RunService.Heartbeat:Connect(function(dt)
		for i = #T, 1, -1 do
			local q = T[i]
			q.t += dt
			q.v -= Vector3.new(0, A.gravedad * Config.E * dt, 0)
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
	end)
end

return Armas

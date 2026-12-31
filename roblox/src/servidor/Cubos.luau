--!strict
-- Las torres de cubos flotantes: llegar a la cima dorada paga una vez al día cada una.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.Compartido.Config)
local Datos = require(script.Parent.Datos)
local Gancho = require(script.Parent.Gancho)
local Retos = require(script.Parent.Retos)
local Aviso: RemoteEvent = ReplicatedStorage.Remotos.Aviso
local Cubos = {}

local function revisa(j: Player, torre: string, cima: BasePart)
	local c, p = j.Character, Datos.de(j)
	local r, h = c and c:FindFirstChild("HumanoidRootPart"), c and c:FindFirstChildOfClass("Humanoid")
	if not p or not r or not r:IsA("BasePart") or not h or h.Health <= 0 or not Gancho.enPiso(j) then
		return
	end
	local d = cima.CFrame:PointToObjectSpace(r.Position)
	local s = cima.Size / 2
	if math.abs(d.X) > s.X + 1 or math.abs(d.Z) > s.Z + 1 or d.Y < s.Y or d.Y > s.Y + 6 then
		return
	end
	local hoy = os.time() // 86400
	if p.cimas[torre] == hoy then
		return
	end
	local premio = (Config.Cimas :: any)[torre] or 200
	p.cimas[torre] = hoy
	Datos.suma(j, premio)
	Retos.suma(j, "cimas")
	Aviso:FireClient(j, `¡Cima de {torre}! +${premio}. Mañana hay otro premio.`)
end

function Cubos.inicia()
	local ciudad = Workspace:FindFirstChild("Ciudad")
	local casa = ciudad and ciudad:FindFirstChild("Cubos")
	local cimas: { [string]: BasePart } = {}
	for _, m in if casa then casa:GetChildren() else {} do
		local q = m:FindFirstChild("Cima")
		if q and q:IsA("BasePart") then
			cimas[m.Name] = q
		end
	end
	task.spawn(function()
		while true do
			task.wait(0.5)
			for _, j in Players:GetPlayers() do
				for n, q in cimas do
					local ok, e = pcall(revisa, j, n, q)
					if not ok then
						warn("Cubos:", e)
					end
				end
			end
		end
	end)
end

return Cubos

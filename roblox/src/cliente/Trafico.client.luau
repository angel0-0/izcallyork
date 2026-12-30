--!strict
-- Dibuja el tráfico: el servidor dice cuánto avanzó cada auto y aquí se mueve parejo entre un aviso y otro.
-- Los choques contra ti también son de aquí, porque la física de tu personaje y de tu auto vive en tu teléfono.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Ruta = require(Compartido:WaitForChild("Ruta"))
local Zona = require(Compartido:WaitForChild("Zona"))

local ES = Config.E
local rutas = {}
for i, p in Zona.rutas do
	rutas[i] = Ruta.nueva(p)
end
type Vista = { m: Model, ch: Part, F: any, s: number, giro: number }
local V: { [Instance]: Vista } = {}
local casa = Instance.new("Folder")
casa.Name = "TraficoVisto"
casa.Parent = Workspace

local function crea(o: Instance): Vista
	local tipo = o:GetAttribute("Tipo") :: string
	local F = (Config.Autos :: any)[tipo]
	local m = Instance.new("Model")
	m.Name = "AutoTrafico"
	m:SetAttribute("Tipo", tipo)
	m:SetAttribute("Color", o:GetAttribute("Color"))
	local ch = Instance.new("Part")
	ch.Name = "Chasis"
	ch.Size = Vector3.new(F.ancho * 0.94, F.alto * 0.8, F.largo * 0.96) * ES
	ch.Transparency, ch.Anchored = 1, true
	-- el servidor no conoce esta pieza: el gancho no debe agarrarse de ella
	ch.CanQuery, ch.CanTouch = false, false
	ch.Parent = m
	m.PrimaryPart = ch
	m.Parent = casa
	CollectionService:AddTag(m, "Carro") -- Apariencias le pone la carrocería y Manejo le gira las llantas
	return { m = m, ch = ch, F = F, s = o:GetAttribute("S") :: number, giro = 0 }
end

local f = ReplicatedStorage:WaitForChild("Trafico", 30)
if not f then
	return
end
f.ChildRemoved:Connect(function(o)
	local v = V[o]
	if v then
		V[o] = nil
		v.m:Destroy()
	end
end)

RunService.PreSimulation:Connect(function(dt)
	for _, o in f:GetChildren() do
		local r = rutas[(o:GetAttribute("Ruta") or 0) :: number]
		if not r then
			continue
		end
		local v = V[o]
		if not v then
			v = crea(o)
			V[o] = v
		end
		if o:GetAttribute("Fuera") then
			v.s = 0
			v.ch.CFrame = CFrame.new(0, -400, 0)
			v.ch.AssemblyLinearVelocity = Vector3.zero
			continue
		end
		local s, vel = o:GetAttribute("S") :: number, o:GetAttribute("V") :: number
		-- avanza a su velocidad y se acerca poco a poco a lo que dice el servidor
		v.s += vel * dt
		local falta = (s + vel * 0.1 - v.s + r.largo / 2) % r.largo - r.largo / 2
		v.s = if math.abs(falta) > 12 * ES then s else (v.s + falta * math.min(1, dt * 4)) % r.largo
		local eje = v.F.eje * ES / 2
		local a, b = Ruta.en(r, v.s + eje), Ruta.en(r, v.s - eje)
		local _, d = Ruta.en(r, v.s + eje * 2)
		if (a - b).Magnitude < 0.1 then
			continue
		end
		local cf = CFrame.lookAt((a + b) / 2, a)
		v.giro += (math.clamp(cf:VectorToObjectSpace(d).X * -1, -0.6, 0.6) - v.giro) * math.min(1, dt * 6)
		v.m:SetAttribute("Giro", -v.giro)
		v.ch.CFrame = cf * CFrame.new(0, v.F.centro * ES, 0)
		v.ch.AssemblyLinearVelocity = cf.LookVector * vel
	end
end)

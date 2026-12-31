-- Prueba de armas con dos personas simuladas: cuántos ataques toma noquear, protección al levantarse, plaza segura y compra.
-- Se usa igual que grupo.server.luau, con ExecuteMultiplayerTestAsync(2, "armas") y grupo.client.luau. No va en el juego.
local Players = game:GetService("Players")
local STS = game:GetService("StudioTestService")
if STS:GetTestArgs() ~= "armas" then
	return
end
local out = {}
local function di(...)
	local t = {}
	for i = 1, select("#", ...) do
		t[i] = tostring((select(i, ...)))
	end
	table.insert(out, table.concat(t, " "))
end
local ok, e = pcall(function()
	repeat
		task.wait(0.3)
		local n = 0
		for _, j in Players:GetPlayers() do
			n += if j.Character and j.Character:FindFirstChild("HumanoidRootPart") and j:GetAttribute("Dinero") then 1 else 0
		end
	until n >= 2
	task.wait(2)
	local M = game.ServerScriptService.Modulos
	local Datos, Bandos, Armas, Gancho, Buscado = require(M.Datos), require(M.Bandos), require(M.Armas), require(M.Gancho), require(M.Buscado)
	-- de cerca, el policía arrestaría a quien le pega: aquí solo se miden las armas
	local Config = require(game.ReplicatedStorage.Compartido.Config) :: any
	Config.Robo.agarre = 1e9
	local L = Players:GetPlayers()
	local a, b = L[1], L[2]
	Bandos.pon(a, "Barrio")
	Bandos.pon(b, "Policias")
	local function pon(j, p, mira)
		j.Character:PivotTo(CFrame.lookAt(p, mira))
		Gancho.mueve(j)
	end
	local function careo(base, lejos)
		local pa, pb = base, base + Vector3.new(lejos, 0, 0)
		pon(a, pa, pb)
		pon(b, pb, pa)
	end
	local caja = workspace.CajaFuerte.Position + Vector3.new(8, 4, 0)
	di("compra sin dinero:", Armas.compra(a, "pintura"))
	Datos.suma(a, 30000)
	for _, id in { "bat", "chancla", "confeti", "pintura" } do
		di("compra", id, Armas.compra(a, id))
	end
	di("repetida:", Armas.compra(a, "bat"))
	for _, q in { { "puno", 5, 0.36 }, { "bat", 6, 0.55 }, { "chancla", 30, 1.6 }, { "confeti", 18, 0.85 }, { "pintura", 40, 0.4 }, { "lanza", 24, 0.85 } } do
		local id, lejos, cada = q[1], q[2], q[3]
		Armas.sinEscudo(a)
		Armas.sinEscudo(b)
		careo(caja, lejos)
		task.wait(0.4)
		if a:GetAttribute("Arma") ~= id then
			Armas.saca(a, id)
		end
		local n, t0, cayo = 0, os.clock(), false
		while os.clock() - t0 < 6 and not cayo do
			n += 1
			careo(caja, lejos)
			task.wait(0.06)
			a:SetAttribute("Apunta", Vector3.new(1, math.random() * 1e-3, 0).Unit)
			local t1 = os.clock()
			while os.clock() - t1 < cada and not cayo do
				task.wait(0.03)
				cayo = b:GetAttribute("Noqueado") == true
			end
		end
		a:SetAttribute("Apunta", nil)
		di(id, "a", lejos, "studs:", if cayo then "noquea" else "NO noquea, aguante " .. tostring(b:GetAttribute("Aguante")), "ataques", n, string.format("en %.1f s", os.clock() - t0))
		if cayo then
			task.wait(3.3)
			di("  se levanta:", b:GetAttribute("Noqueado"), "aguante", b:GetAttribute("Aguante"), "escudo", b.Character:FindFirstChildOfClass("ForceField") ~= nil, "vida", b.Character.Humanoid.Health)
		else
			task.wait(1.5)
		end
	end
	di("estrellas por pegarle a la policía:", Buscado.nivel(a))
	-- en la plaza segura no se vale (a trae estrellas, b no)
	local plaza
	for _, o in workspace:GetDescendants() do
		if o.Name == "ApareceCiviles" then
			plaza = o.Position + Vector3.new(0, 5, 0)
			break
		end
	end
	Armas.sinEscudo(b)
	careo(plaza, 5)
	task.wait(0.4)
	di("en la plaza, Barrio a policía:", Armas.cuenta(a, b), "policía a buscado:", Armas.cuenta(b, a))
end)
if not ok then
	di("ERROR", e)
end
STS:EndTest(table.concat(out, "\n"))

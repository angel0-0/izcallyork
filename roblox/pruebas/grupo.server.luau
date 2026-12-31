-- Prueba con cinco personas simuladas: cupos, arresto por cercanía, civiles intocables y empujones entre bandos.
-- Va como Script en ServerScriptService, junto con grupo.client.luau en StarterPlayerScripts, y se lanza desde un complemento o el MCP de Studio:
--   game:GetService("StudioTestService"):ExecuteMultiplayerTestAsync(5, "grupo")   → regresa el resultado en texto. No va en el juego.
local Players = game:GetService("Players")
local STS = game:GetService("StudioTestService")
if STS:GetTestArgs() ~= "grupo" then return end
local out = {}
local function di(...) table.insert(out, table.concat({ ... }, " ")) end
local ok, e = pcall(function()
	local N = 5
	local t0 = os.clock()
	repeat task.wait(.3) local L = Players:GetPlayers() local n = 0 for _, j in L do if j.Character and j.Character:FindFirstChild("HumanoidRootPart") and j:GetAttribute("Dinero") then n += 1 end end until n >= N or os.clock() - t0 > 45
	local J = Players:GetPlayers()
	di("personas", tostring(#J), string.format("en %.0f s", os.clock() - t0))
	task.wait(3)
	local M = game.ServerScriptService.Modulos
	local Robos, Bandos, Datos, Armas = require(M.Robos), require(M.Bandos), require(M.Datos), require(M.Armas)
	-- cupos: 5 personas, Barrio 40 % (2) y Policías 30 % (2)
	for i, b in { "Barrio", "Barrio", "Barrio", "Policias", "Policias" } do local si, por = Bandos.cambia(J[i], b) di("cupo", b, tostring(si), por or "") end
	local si, por = Bandos.cambia(J[1], "Civiles") di("cambio seguido", tostring(si), por or "")
	for i, b in { "Barrio", "Policias", "Civiles", "Barrio", "Policias" } do Bandos.pon(J[i], b) end
	local lad, pol, civ = J[1], J[2], J[3]
	local caja = workspace.CajaFuerte
	local base = caja.Position + Vector3.new(0, 4, 0)
	local Gancho = require(M.Gancho)
	local function pon(j, d) j.Character:PivotTo(CFrame.new(base + d)) Gancho.mueve(j) end
	for i, j in J do pon(j, Vector3.new(60 + i * 14, 0, 0)) end task.wait(1)
	pon(lad, Vector3.new(8, 0, 0)) pon(civ, Vector3.new(8, 0, 5)) task.wait(1)
	-- sin botín no hay arresto aunque el policía esté pegado
	pon(pol, Vector3.new(12, 0, 0)) task.wait(3) di("sin botín, preso:", tostring(lad:GetAttribute("Preso")))
	pon(pol, Vector3.new(60, 0, 0)) task.wait(.5)
	Robos.roba(civ) di("roba un civil, botín:", tostring(civ:GetAttribute("Botin")))
	Robos.roba(lad) di("roba Barrio, botín:", tostring(lad:GetAttribute("Botin")), "civil pegado")
	task.wait(3) di("civil pegado 3 s, preso:", tostring(lad:GetAttribute("Preso")))
	-- lanzachihuahuas entre personas
	local function tiro(de, a, t) if de:GetAttribute("Arma") ~= "lanza" then Armas.saca(de, "lanza") end pon(a, Vector3.new(8, 0, 0)) pon(de, Vector3.new(26, 0, 0)) task.wait(1.2) local p0, h = a.Character:GetPivot().Position, 0 de:SetAttribute("Apunta", (a.Character:GetPivot().Position - Vector3.new(0, 2.6, 0) - de.Character:GetPivot().Position).Unit) for _ = 1, 25 do task.wait(.05) h = math.max(h, a.Character:GetPivot().Position.Y - p0.Y) end de:SetAttribute("Apunta", nil) di("tiro", t, string.format("subió %.1f studs, arma %s", h, tostring(de:GetAttribute("Arma")))) task.wait(1.5) end
	pon(civ, Vector3.new(60, 0, 30))
	tiro(pol, lad, "policía a buscado:") tiro(lad, pol, "Barrio a policía:")
	pon(lad, Vector3.new(80, 0, 0)) task.wait(.5) tiro(pol, civ, "policía a civil:")
	-- arresto por cercanía
	pon(lad, Vector3.new(8, 0, 0)) task.wait(.5) local d0 = pol:GetAttribute("Dinero") pon(pol, Vector3.new(12, 0, 0)) local t1 = os.clock() repeat task.wait(.1) until lad:GetAttribute("Preso") or os.clock() - t1 > 6
	task.wait(.4)
	di("arresto", lad:GetAttribute("Preso") and string.format("a los %.1f s", os.clock() - t1 - .4) or "NO", "premio", tostring(pol:GetAttribute("Dinero") - d0), "puntos", tostring(pol:GetAttribute("PuntosPatrullero")), "botín", tostring(lad:GetAttribute("Botin")), "altura", math.floor(lad.Character:GetPivot().Position.Y))
	-- protección al aparecer: no lo mueven; si dispara, la pierde
	local otro = J[4]
	otro:LoadCharacterAsync() task.wait(1) otro:SetAttribute("Buscado", true)
	local function escudo() return tostring(otro.Character:FindFirstChildOfClass("ForceField") ~= nil) end
	di("recién aparecido, escudo", escudo()) tiro(pol, otro, "policía a recién aparecido:")
	if otro:GetAttribute("Arma") ~= "lanza" then Armas.saca(otro, "lanza") task.wait(.3) end otro:SetAttribute("Apunta", Vector3.new(0, 0, 1)) task.wait(.4) otro:SetAttribute("Apunta", nil) di("tras disparar, escudo", escudo())
	-- reiniciar el personaje con el policía encima no salva del arresto, y un policía con escudo no arresta
	local pol2 = J[5]
	local Buscado = require(M.Buscado)
	Bandos.pon(otro, "Barrio") Bandos.pon(pol2, "Policias") Armas.sinEscudo(otro) Buscado.falta(otro, 2)
	for i, j in J do if j ~= otro and j ~= pol2 and not Robos.preso(j) then pon(j, Vector3.new(90 + i * 14, 0, 0)) end end
	local e = Instance.new("ForceField") e.Parent = pol2.Character
	pon(otro, Vector3.new(8, 0, 0)) pon(pol2, Vector3.new(12, 0, 0)) task.wait(2.8) di("policía con escudo, preso:", tostring(otro:GetAttribute("Preso")))
	Armas.sinEscudo(pol2) pon(otro, Vector3.new(8, 0, 0)) pon(pol2, Vector3.new(12, 0, 0)) task.wait(1.2) local d5 = pol2:GetAttribute("Dinero") otro.Character.Humanoid.Health = 0 task.wait(.7) di("reinicia agarrado, preso:", tostring(otro:GetAttribute("Preso")), "policía +" .. pol2:GetAttribute("Dinero") - d5) task.wait(6.5) di("reaparece a", math.floor(otro.Character:GetPivot().Position.Y), "de altura")
	Robos.libera(otro) task.wait(2.5) di("libre, a", math.floor(otro.Character:GetPivot().Position.Y), "de altura")
	di("tabla", pol.leaderstats.Rango.Value, pol.leaderstats.Nivel.Value)
end)
if not ok then di("ERROR", tostring(e)) end
STS:EndTest(table.concat(out, "\n"))

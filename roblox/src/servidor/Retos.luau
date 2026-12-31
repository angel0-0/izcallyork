--!strict
-- Lleva la cuenta de los retos y los paga una sola vez. Los demás módulos avisan con Retos.suma; lo que se puede medir
-- sin avisos (paquetes, cajas, nivel, volante, azotea) se revisa aquí cada segundo.
-- En p.retos conviven dos cosas: "c_" + contador = cuánto lleva, y "ya_" + id = 1 si ese reto ya se pagó.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.Compartido.Config)
local Lista = require(ReplicatedStorage.Compartido.Retos)
local Datos = require(script.Parent.Datos)
local Aviso: RemoteEvent = ReplicatedStorage.Remotos.Aviso

export type Avance = { id: string, nombre: string, descripcion: string, meta: number, premio: number, avance: number, listo: boolean }

local TOPE = 1e9
local SEGUNDOS_AZOTEA = 3 -- revisiones seguidas de pie arriba: pasar volando no cuenta
local AZOTEA = { Edificio = true, Pretil = true, Tinaco = true } :: { [string]: boolean } -- piezas de genera.mjs
local Retos = {}
local arriba: { [Player]: { n: number, m: number } } = {}
local piso: RaycastParams? = nil

local conocidos: { [string]: boolean } = {}
for _, r in Lista do
	conocidos[r.contador] = true
end

local function guardado(j: Player): { [string]: number }?
	local p = Datos.de(j) :: any
	local t = p and p.retos
	return if type(t) == "table" then t else nil
end

-- deja el contador en ese valor (nunca baja) y paga lo que se haya cumplido
local function avanza(j: Player, t: { [string]: number }, contador: string, valor: number)
	local k = "c_" .. contador
	local v = math.min(math.max(t[k] or 0, valor), TOPE)
	if t[k] ~= v then
		t[k] = v
	end
	for _, r in Lista do
		local ya = "ya_" .. r.id
		if r.contador == contador and v >= r.meta and not t[ya] then
			-- primero la marca y luego el dinero, sin esperas en medio: los dos se guardan juntos en el mismo perfil
			t[ya] = 1
			Datos.suma(j, r.premio)
			Datos.publica(j)
			Aviso:FireClient(j, `Reto cumplido: {r.nombre} · +${r.premio}`)
		end
	end
end

local function sirve(contador: string, n: number): boolean
	if not conocidos[contador] then
		warn("Retos: no existe el contador", contador)
		return false
	end
	return n == n and n > 0
end

function Retos.suma(j: Player, contador: string, cuanto: number?)
	local n = cuanto or 1
	local t = guardado(j)
	if t and sirve(contador, n) then
		avanza(j, t, contador, (t["c_" .. contador] or 0) + n)
	end
end

function Retos.pon(j: Player, contador: string, valor: number)
	local t = guardado(j)
	if t and sirve(contador, valor) then
		avanza(j, t, contador, valor)
	end
end

function Retos.de(j: Player): { Avance }
	local t: { [string]: number } = guardado(j) or {}
	local sale: { Avance } = {}
	for _, r in Lista do
		local ya = t["ya_" .. r.id] ~= nil
		table.insert(sale, {
			id = r.id,
			nombre = r.nombre,
			descripcion = r.descripcion,
			meta = r.meta,
			premio = r.premio,
			avance = if ya then r.meta else math.min(t["c_" .. r.contador] or 0, r.meta),
			listo = ya,
		})
	end
	return sale
end

-- metros sobre el suelo si está de pie en un edificio; 0 si no
local function altura(c: Model, raiz: BasePart): number
	local q = piso
	if not q then
		return 0
	end
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = { c }
	local pie = Workspace:Raycast(raiz.Position, Vector3.new(0, -5, 0), rp)
	if not pie or not AZOTEA[pie.Instance.Name] then
		return 0
	end
	-- este rayo solo ve el suelo, así que atraviesa el edificio
	local abajo = Workspace:Raycast(pie.Position, Vector3.new(0, -2000, 0), q)
	return if abajo then (pie.Position.Y - abajo.Position.Y) / Config.E else 0
end

local function revisa(j: Player)
	local p = Datos.de(j)
	if not p then
		return
	end
	-- estos ya los cuenta el perfil: así también vale lo que se hizo antes de que hubiera retos
	Retos.pon(j, "entregas", p.encargos)
	Retos.pon(j, "cajas", p.cajas)
	local nivel = j:GetAttribute("Nivel")
	if type(nivel) == "number" then
		Retos.pon(j, "nivel", nivel)
	end

	local c = j.Character
	local h = c and c:FindFirstChildOfClass("Humanoid")
	local raiz = c and c:FindFirstChild("HumanoidRootPart")
	if not c or not h or h.Health <= 0 or not raiz or not raiz:IsA("BasePart") then
		arriba[j] = nil
		return
	end
	local asiento = h.SeatPart
	if asiento then
		arriba[j] = nil
		local m = asiento.Parent
		local tipo = m and m:IsA("Model") and m:GetAttribute("Tipo")
		if asiento.Name == "Volante" and type(tipo) == "string" then
			Retos.pon(j, if tipo == "moto" or tipo == "motoneta" then "moto" else "auto", 1)
		end
		return
	end
	local m = altura(c, raiz)
	if m <= 0 then
		arriba[j] = nil
		return
	end
	-- cuenta lo más bajo de los últimos segundos seguidos arriba
	local a = arriba[j]
	if not a or m < a.m - 1 or m > a.m + 1 then
		a = { n = 0, m = m }
		arriba[j] = a
	end
	a.n += 1
	a.m = math.min(a.m, m)
	if a.n > SEGUNDOS_AZOTEA then
		Retos.pon(j, "azotea", math.floor(a.m))
	end
end

function Retos.inicia()
	local ciudad = Workspace:FindFirstChild("Ciudad")
	local suelo = ciudad and ciudad:FindFirstChild("Suelo")
	if suelo then
		local q = RaycastParams.new()
		q.FilterType = Enum.RaycastFilterType.Include
		q.FilterDescendantsInstances = { suelo }
		piso = q
	else
		warn("Retos: no está Ciudad.Suelo, el reto de la azotea no se puede medir")
	end
	Players.PlayerRemoving:Connect(function(j)
		arriba[j] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(1)
			for _, j in Players:GetPlayers() do
				-- un error con una persona no debe parar la revisión de las demás
				local ok, e = pcall(revisa, j)
				if not ok then
					warn("Retos:", e)
				end
			end
		end
	end)
end

return Retos

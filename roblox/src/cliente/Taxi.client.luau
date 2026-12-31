--!strict
-- Dibuja a la gente de la calle: vecinos que caminan (servidor/Gente) y pasajeros que esperan taxi (servidor/Taxi).
-- También el destino del pasaje y lo que va diciendo. El servidor decide todo; aquí solo se ve.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage:WaitForChild("Compartido"):WaitForChild("Config"))
local yo = Players.LocalPlayer

local ES = Config.E
local TINTA, PAPEL, VERDE = Color3.fromHex("1b1620"), Color3.fromHex("f6ecd2"), Color3.fromHex("3ddc6a")
local BAJA = 9 -- metros; el mismo número que servidor/Taxi
local LEJOS = 220 * ES -- más allá no se les mueven las piernas
local AVISO = 0.22 -- segundos: apenas más que lo que tarda en llegar la siguiente posición

local function letrero(padre: Instance, ancho: number, sube: number, color: Color3, lejos: number): (BillboardGui, TextLabel)
	local b = Instance.new("BillboardGui")
	b.Size = UDim2.fromOffset(ancho, 38)
	b.AlwaysOnTop, b.MaxDistance = true, lejos
	b.StudsOffsetWorldSpace = Vector3.new(0, sube, 0)
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(1, 1)
	l.Font, l.TextSize, l.TextColor3 = Enum.Font.Bangers, 24, TINTA
	l.BackgroundColor3, l.BorderSizePixel, l.Text = color, 0, ""
	local u = Instance.new("UIStroke")
	u.Thickness, u.Color, u.ApplyStrokeMode = 3, TINTA, Enum.ApplyStrokeMode.Border
	u.Parent = l
	l.Parent = b
	b.Parent = padre
	return b, l
end

-- ---------- cuerpos ----------
local PIEL = { "f1c9a5", "d9a066", "b97a4b", "8d5a3a", "e8b98d" }
local ROPA = { "e2442f", "2b86c5", "f7c531", "5fae3e", "7d4bb0", "f4efe2", "e8792b", "1fae9a", "d65f9a" }
local PANTALON = { "2a3550", "4a4038", "1f1c24", "6b7280", "7a5a3a", "35506b" }
local PELO = { "1b1620", "3a2618", "5a3a22", "8d8a86", "26242c" }

type Persona = {
	m: Model, piezas: { BasePart }, taxi: BillboardGui?, espera: boolean,
	pos: Vector3, de: Vector3, a: Vector3, t: number,
	dir: Vector3, amp: number, fase: number, puesta: boolean, vista: boolean,
}
local G: { [Instance]: Persona } = {}
local casa = Instance.new("Folder")
casa.Name = "GenteVista"
casa.Parent = Workspace

local function crea(o: Instance, p: Vector3): Persona
	local n = o:GetAttribute("N")
	local az = Random.new(if type(n) == "number" then n else 1)
	local function uno(L: { string }): Color3
		return Color3.fromHex(L[az:NextInteger(1, #L)])
	end
	local piel, ropa, pantalon, pelo = uno(PIEL), uno(ROPA), uno(PANTALON), uno(PELO)
	local m = Instance.new("Model")
	m.Name = "Vecino"
	local piezas: { BasePart } = {}
	local function parte(nombre: string, x: number, y: number, z: number, color: Color3): Part
		local q = Instance.new("Part")
		q.Name, q.Size, q.Color = nombre, Vector3.new(x, y, z), color
		q.Material = Enum.Material.SmoothPlastic
		q.TopSurface, q.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		-- solo se ven: ni chocan, ni las agarra el gancho, ni reciben golpes
		q.Anchored, q.CanCollide, q.CanQuery, q.CanTouch = true, false, false, false
		q.Parent = m
		table.insert(piezas, q)
		return q
	end
	-- el mismo orden que en dibuja()
	parte("PiernaI", 0.8, 2.4, 0.9, pantalon)
	parte("PiernaD", 0.8, 2.4, 0.9, pantalon)
	parte("Torso", 1.8, 2, 1, ropa)
	parte("BrazoI", 0.6, 1.9, 0.7, ropa)
	parte("BrazoD", 0.6, 1.9, 0.7, ropa)
	local cabeza = parte("Cabeza", 1.15, 1.15, 1.15, piel)
	parte("Pelo", 1.25, 0.4, 1.25, pelo)
	local cara = Instance.new("Decal")
	cara.Texture, cara.Face = "rbxasset://textures/face.png", Enum.NormalId.Front
	cara.Parent = cabeza
	local espera = o.Parent ~= nil and o.Parent.Name == "Pasajeros"
	local taxi: BillboardGui? = nil
	if espera and not o:GetAttribute("Baja") then
		local b, l = letrero(cabeza, 84, 3, VERDE, 1500)
		l.Text = "¡Taxi!"
		taxi = b
	end
	m.Parent = casa
	return { m = m, piezas = piezas, taxi = taxi, espera = espera, pos = p, de = p, a = p, t = 1, dir = Vector3.zAxis, amp = 0, fase = az:NextNumber(0, 6), puesta = false, vista = false }
end

local function dibuja(v: Persona, partes: { BasePart }, donde: { CFrame })
	local b = CFrame.lookAt(v.pos, v.pos + v.dir)
	local a = math.sin(v.fase) * 0.6 * v.amp
	local function pon(cf: CFrame)
		table.insert(donde, b * cf)
	end
	for _, q in v.piezas do
		table.insert(partes, q)
	end
	pon(CFrame.new(-0.45, 2.4, 0) * CFrame.Angles(a, 0, 0) * CFrame.new(0, -1.2, 0))
	pon(CFrame.new(0.45, 2.4, 0) * CFrame.Angles(-a, 0, 0) * CFrame.new(0, -1.2, 0))
	pon(CFrame.new(0, 3.4, 0))
	pon(CFrame.new(-1.2, 4.3, 0) * CFrame.Angles(-a * 0.8, 0, 0) * CFrame.new(0, -0.85, 0))
	if v.espera then
		-- brazo en alto, saludando
		pon(CFrame.new(1.2, 4.3, 0) * CFrame.Angles(0, 0, 2.7 + math.sin(v.fase) * 0.3) * CFrame.new(0, -0.85, 0))
	else
		pon(CFrame.new(1.2, 4.3, 0) * CFrame.Angles(a * 0.8, 0, 0) * CFrame.new(0, -0.85, 0))
	end
	pon(CFrame.new(0, 4.98, 0))
	pon(CFrame.new(0, 5.6, 0.05))
	v.puesta, v.vista = true, true
end

local function mueve(o: Instance, dt: number, ojo: Vector3, ocupado: boolean, partes: { BasePart }, donde: { CFrame })
	local a = o:GetAttribute("P")
	if typeof(a) ~= "Vector3" then
		return
	end
	local v = G[o]
	if not v then
		v = crea(o, a)
		G[o] = v
	end
	if a ~= v.a then
		v.de, v.a, v.t = if (a - v.pos).Magnitude > 12 then a else v.pos, a, 0
	end
	local antes = v.pos
	if v.t < 1 then
		v.t = math.min(1, v.t + dt / AVISO)
		v.pos = v.de:Lerp(v.a, v.t)
	end
	if v.taxi then
		v.taxi.Enabled = not ocupado
	end
	if v.vista and (v.pos - ojo).Magnitude > LEJOS then
		if v.pos ~= antes then
			v.puesta = false -- caminó sin dibujarse: al acercarse se pone en su lugar
		end
		return
	end
	local d = Vector3.new(v.pos.X - antes.X, 0, v.pos.Z - antes.Z)
	local anda = d.Magnitude > 1e-3 and d.Magnitude < 3
	v.amp += ((if anda then 1 else 0) - v.amp) * math.min(1, dt * 9)
	local mira = v.dir
	if v.espera then
		v.fase += dt * 7
		local q = Vector3.new(ojo.X - v.pos.X, 0, ojo.Z - v.pos.Z)
		if q.Magnitude > 1 then
			mira = q.Unit
		end
	elseif anda then
		v.fase += d.Magnitude * 1.5
		mira = d.Unit
	elseif v.puesta and v.amp < 0.01 then
		return -- de pie y ya dibujado
	end
	local g = v.dir:Lerp(mira, math.min(1, dt * 8))
	-- media vuelta exacta: el promedio puede quedar en cero
	v.dir = if g.Magnitude > 0.05 then g.Unit else mira
	dibuja(v, partes, donde)
end

local carpetas: { Instance } = {}
local function sigue(nombre: string)
	task.spawn(function()
		local f = ReplicatedStorage:WaitForChild(nombre, 60)
		if not f then
			return
		end
		f.ChildRemoved:Connect(function(o)
			local v = G[o]
			if v then
				G[o] = nil
				v.m:Destroy()
			end
		end)
		table.insert(carpetas, f)
	end)
end
sigue("Gente")
sigue("Pasajeros")

-- ---------- destino del pasaje ----------
local marca = Instance.new("Part")
marca.Name = "DestinoPasaje"
marca.Shape = Enum.PartType.Cylinder
marca.Size = Vector3.new(60, 8 * ES, 8 * ES) -- el eje del cilindro es X: se acuesta para que quede parado
marca.Anchored, marca.CanCollide, marca.CanQuery, marca.CanTouch, marca.CastShadow = true, false, false, false, false
marca.Material, marca.Color, marca.Transparency = Enum.Material.Neon, VERDE, 0.7
local _, rotulo = letrero(marca, 190, 10, VERDE, 5000)

-- ---------- lo que dice ----------
local SUBE = {
	"¡Qué bueno que paraste! Ya me estaba saliendo raíz.",
	"Buenas. Voy tarde, pero con estilo.",
	"Con cuidado, que traigo tamales.",
	"Al fin. El último taxi me vio y aceleró.",
	"¿Hay cambio de quinientos? Es broma... creo.",
}
local CAMINO = {
	"Yo me sé un atajo, pero la última vez acabé en Toluca.",
	"¿Le subes al radio? Esa rola me la sé toda.",
	"Hoy sí hay tráfico. Bueno, como siempre.",
	"Mi perro maneja mejor, pero no le dan licencia.",
	"¿Huele a tacos o es mi imaginación?",
	"Si llegamos antes, te invito un esquite.",
	"Ese bache ya tiene hasta nombre.",
	"No es por presionar, pero dejé los frijoles en la lumbre.",
	"En esta esquina había una tortillería buenísima.",
	"Vas muy bien. No voltees, pero vas muy bien.",
}
local GOLPE = {
	"¡Ay, mis tamales!",
	"¡Eso no era un tope!",
	"Ahí se fue tu propina, eh.",
	"¡Mi café! Lo traigo de sombrero.",
	"¿También venden casco?",
}
local LLEGA = {
	"¡Servicio de primera! Te recomiendo con mi tía.",
	"Llegué completo todo: yo y los tamales.",
	"Aquí mero. ¡Gracias!",
	"Cinco estrellas y un esquite.",
}
local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn = "Taxi", false
local globo = Instance.new("TextLabel")
globo.AnchorPoint, globo.Position = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 132) -- abajo de los avisos
globo.Size, globo.AutomaticSize = UDim2.fromOffset(420, 38), Enum.AutomaticSize.Y
globo.Font, globo.TextSize, globo.TextColor3, globo.TextWrapped = Enum.Font.GothamMedium, 18, TINTA, true
globo.BackgroundColor3, globo.BorderSizePixel, globo.Visible = PAPEL, 0, false
local orilla = Instance.new("UIStroke")
orilla.Thickness, orilla.Color, orilla.ApplyStrokeMode = 3, VERDE, Enum.ApplyStrokeMode.Border
orilla.Parent = globo
globo.Parent = gui
gui.Parent = yo:WaitForChild("PlayerGui")

local azar = Random.new()
local nGlobo, ultima, siguiente = 0, "", 0
local function dice(L: { string })
	local t = L[azar:NextInteger(1, #L)]
	if t == ultima then
		t = L[(table.find(L, t) or 1) % #L + 1]
	end
	ultima = t
	nGlobo += 1
	local n = nGlobo
	globo.Text, globo.Visible = `“{t}”`, true
	siguiente = os.clock() + azar:NextNumber(11, 18)
	task.delay(4.5, function()
		if n == nGlobo then
			globo.Visible = false
		end
	end)
end

local function raiz(): BasePart?
	local c = yo.Character
	local r = c and c:FindFirstChild("HumanoidRootPart")
	return if r and r:IsA("BasePart") then r else nil
end

local va: Vector3? = nil
local function cambia()
	local p = yo:GetAttribute("Pasaje")
	if typeof(p) == "Vector3" then
		va = p
		marca.CFrame = CFrame.new(p + Vector3.new(0, 28, 0)) * CFrame.Angles(0, 0, math.pi / 2)
		marca.Parent = Workspace
		dice(SUBE)
	else
		local r = raiz()
		if va and r and (r.Position - va).Magnitude < (BAJA + 5) * ES then
			dice(LLEGA)
		else
			globo.Visible = false
		end
		va = nil
		marca.Parent = nil
	end
end
yo:GetAttributeChangedSignal("Pasaje"):Connect(cambia)
if yo:GetAttribute("Pasaje") ~= nil then
	cambia()
end
yo:GetAttributeChangedSignal("PasajeG"):Connect(function()
	local n = yo:GetAttribute("PasajeG")
	if type(n) == "number" and n > 0 then
		dice(GOLPE)
	end
end)

RunService.Heartbeat:Connect(function(dt)
	local cam = Workspace.CurrentCamera
	if cam then
		local partes: { BasePart }, donde: { CFrame } = {}, {}
		for _, f in carpetas do
			for _, o in f:GetChildren() do
				mueve(o, dt, cam.CFrame.Position, va ~= nil, partes, donde)
			end
		end
		if #partes > 0 then
			Workspace:BulkMoveTo(partes, donde, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end
	local r = raiz()
	if va and r then
		local m = (va - r.Position).Magnitude / ES
		rotulo.Text = if m < BAJA then "¡Aquí! Detente" else `Pasaje · {math.floor(m)} m`
		if os.clock() > siguiente then
			dice(CAMINO)
		end
	end
end)

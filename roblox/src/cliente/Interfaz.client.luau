--!strict
-- Dinero, cargas del gancho, avisos, destino del encargo, bandos y cajas
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Remotos = ReplicatedStorage:WaitForChild("Remotos")
local Config = require(Compartido:WaitForChild("Config"))
local Catalogo = require(Compartido:WaitForChild("Catalogo"))
local Progreso = require(Compartido:WaitForChild("Progreso"))
local Pide = Remotos:WaitForChild("Pide") :: RemoteFunction
local yo = Players.LocalPlayer

local TINTA, PAPEL, AMA, ROJO = Color3.fromHex("1b1620"), Color3.fromHex("f6ecd2"), Color3.fromHex("f7c531"), Color3.fromHex("e2442f")
local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.ZIndexBehavior = "Izcalli", false, Enum.ZIndexBehavior.Sibling
gui.Parent = yo:WaitForChild("PlayerGui")

local function crea(clase: string, props: { [string]: any }, padre: Instance?): any
	local o = Instance.new(clase)
	for k, v in props do
		(o :: any)[k] = v
	end
	o.Parent = padre
	return o
end
local function borde(o: Instance, g: number?, c: Color3?)
	crea("UIStroke", { Thickness = g or 3, Color = c or TINTA, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o)
end
local function texto(t: string, tam: number, props: { [string]: any }, padre: Instance?): TextLabel
	local o = crea("TextLabel", { Text = t, TextSize = tam, Font = Enum.Font.Bangers, TextColor3 = TINTA, BackgroundTransparency = 1 }, nil)
	for k, v in props do
		o[k] = v
	end
	o.Parent = padre
	return o
end
local function boton(t: string, props: { [string]: any }, padre: Instance?, f: () -> ()): TextButton
	local o = crea("TextButton", { Text = t, TextSize = 22, Font = Enum.Font.Bangers, TextColor3 = TINTA, BackgroundColor3 = PAPEL, AutoButtonColor = true, BorderSizePixel = 0 }, nil)
	for k, v in props do
		o[k] = v
	end
	borde(o)
	o.Parent = padre
	o.Activated:Connect(f)
	return o
end

-- ---------- siempre a la vista ----------
-- abajo al centro: arriba a la izquierda el chat tapa los botones y se queda con los clics
local menu = crea("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -12), Size = UDim2.fromOffset(600, 42), BackgroundTransparency = 1 }, gui)
crea("UIListLayout", { Padding = UDim.new(0, 9), FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }, menu)
local dinero = texto("$0", 30, { Size = UDim2.fromOffset(116, 40), BackgroundTransparency = 0, BackgroundColor3 = AMA, LayoutOrder = 1 }, menu)
borde(dinero)
local punto = texto("•", 30, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(60, 60), TextColor3 = Color3.new(1, 1, 1) }, gui)
crea("UIStroke", { Thickness = 2, Color = TINTA }, punto)
local aviso = texto("", 26, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 70), Size = UDim2.fromOffset(520, 46), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 0, BackgroundColor3 = PAPEL, Visible = false, TextWrapped = true }, gui)
borde(aviso)
local nAviso = 0
local function avisa(t: string)
	nAviso += 1
	local n = nAviso
	aviso.Text, aviso.Visible = t, true
	task.delay(3.5, function()
		if n == nAviso then
			aviso.Visible = false
		end
	end)
end
(Remotos:WaitForChild("Aviso") :: RemoteEvent).OnClientEvent:Connect(avisa)

local function cambia(k: string, f: (any) -> ())
	yo:GetAttributeChangedSignal(k):Connect(function()
		f(yo:GetAttribute(k))
	end)
	f(yo:GetAttribute(k))
end
cambia("Dinero", function(v)
	dinero.Text = `${v or 0}`
end)
cambia("Cargas", function(v)
	punto.Text = if yo:GetAttribute("TieneGancho") then string.rep("•", math.max(1, v or 0)) else "·"
	punto.TextColor3 = if (v or 0) > 0 then AMA else ROJO
end)

-- ---------- destino del encargo ----------
local marca: Part? = nil
local letrero: TextLabel? = nil
cambia("Destino", function(v)
	if marca then
		marca:Destroy()
		marca, letrero = nil, nil
	end
	if typeof(v) ~= "Vector3" then
		return
	end
	local m = crea("Part", { Shape = Enum.PartType.Cylinder, Size = Vector3.new(60, Config.Encargo.radio * 1.4, Config.Encargo.radio * 1.4), CFrame = CFrame.new(v + Vector3.new(0, 28, 0)) * CFrame.Angles(0, 0, math.pi / 2), Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Material = Enum.Material.Neon, Color = AMA, Transparency = 0.7 }, Workspace)
	local b = crea("BillboardGui", { Size = UDim2.fromOffset(150, 40), AlwaysOnTop = true, MaxDistance = 5000, StudsOffsetWorldSpace = Vector3.new(0, 10, 0) }, m)
	local l = texto("", 24, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 0, BackgroundColor3 = AMA }, b)
	borde(l)
	marca, letrero = m, l
end)
RunService.Heartbeat:Connect(function()
	local c, d = yo.Character, yo:GetAttribute("Destino")
	local r = c and c:FindFirstChild("HumanoidRootPart")
	if letrero and r and r:IsA("BasePart") and typeof(d) == "Vector3" then
		letrero.Text = `Entrega · {math.floor((d - r.Position).Magnitude / Config.E)} m`
	end
end)

-- ---------- botín y galeras ----------
local estado = texto("", 24, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -64), Size = UDim2.fromOffset(420, 40), BackgroundTransparency = 0, BackgroundColor3 = ROJO, TextColor3 = PAPEL, Visible = false }, gui)
borde(estado)
local pagar = boton(`Pagar fianza · ${Config.Robo.fianza}`, { Name = "Fianza", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -112), Size = UDim2.fromOffset(230, 42), BackgroundColor3 = AMA, Visible = false }, gui, function()
	local ok, e = Pide:InvokeServer("fianza")
	if not ok then
		avisa(e)
	end
end)
local function refresca()
	local p, b = yo:GetAttribute("Preso"), yo:GetAttribute("Botin")
	estado.Visible, pagar.Visible = p ~= nil or b ~= nil, p ~= nil
	pagar.Text = `Pagar fianza · ${yo:GetAttribute("Fianza") or Config.Robo.fianza}`
	estado.Text = if p then `En galeras: {p} s` elseif b then `Llevas ${b} de botín: busca la bodega` else ""
end
yo:GetAttributeChangedSignal("Preso"):Connect(refresca)
yo:GetAttributeChangedSignal("Botin"):Connect(refresca)

-- los policías ven a quien trae botín; quien lo trae ve la bodega
local seen: { [Player]: Highlight } = {}
task.spawn(function()
	local Zona = require(Compartido:WaitForChild("Zona"))
	local bod = crea("Part", { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.one, Position = Zona.bodega + Vector3.new(0, 9, 0) }, Workspace)
	local bb = crea("BillboardGui", { Size = UDim2.fromOffset(150, 40), AlwaysOnTop = true, MaxDistance = 5000, Enabled = false }, bod)
	borde(texto("Bodega", 24, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 0, BackgroundColor3 = ROJO, TextColor3 = PAPEL }, bb))
	while true do
		task.wait(0.4)
		bb.Enabled = yo:GetAttribute("Botin") ~= nil
		for _, j in Players:GetPlayers() do
			local c = j.Character
			local ver = j ~= yo and c ~= nil and j:GetAttribute("Buscado") == true and yo.Team ~= nil and yo.Team.Name == "Policias"
			local h = seen[j]
			if ver and (not h or h.Parent ~= c) then
				if h then
					h:Destroy()
				end
				seen[j] = crea("Highlight", { FillColor = ROJO, OutlineColor = AMA, FillTransparency = 0.6 }, c)
			elseif not ver and h then
				h:Destroy()
				seen[j] = nil :: any
			end
		end
	end
end)
Players.PlayerRemoving:Connect(function(j)
	seen[j] = nil :: any
end)

-- ---------- panel ----------
local panel = crea("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0.9, 0, 0.84, 0), BackgroundColor3 = PAPEL, BorderSizePixel = 0, Visible = false, ZIndex = 5 }, gui)
crea("UISizeConstraint", { MaxSize = Vector2.new(760, 620) }, panel)
borde(panel, 5)
-- el chat de Roblox siempre queda encima: se esconde mientras el panel está abierto
panel:GetPropertyChangedSignal("Visible"):Connect(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, not panel.Visible)
end)
local titulo = texto("", 40, { Position = UDim2.fromOffset(20, 10), Size = UDim2.new(1, -90, 0, 44), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = ROJO }, panel)
local lista = crea("ScrollingFrame", { Position = UDim2.fromOffset(16, 62), Size = UDim2.new(1, -32, 1, -78), BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 8, ScrollBarImageColor3 = TINTA }, panel)
crea("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, lista)
crea("UIPadding", { PaddingLeft = UDim.new(0, 5), PaddingRight = UDim.new(0, 16), PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 5) }, lista)
boton("X", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 12), Size = UDim2.fromOffset(42, 42), BackgroundColor3 = ROJO, TextColor3 = PAPEL }, panel, function()
	panel.Visible = false
end)
local orden = 0
local function limpia(t: string)
	titulo.Text = t
	orden = 0
	for _, o in lista:GetChildren() do
		if o:IsA("GuiObject") then
			o:Destroy()
		end
	end
	panel.Visible = true
end
local function renglon(alto: number, color: Color3?): Frame
	orden += 1
	return crea("Frame", { Size = UDim2.new(1, 0, 0, alto), BackgroundColor3 = color or PAPEL, BackgroundTransparency = if color then 0 else 1, BorderSizePixel = 0, LayoutOrder = orden }, lista)
end
local function parrafo(t: string)
	orden += 1
	texto(t, 17, { Font = Enum.Font.GothamMedium, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = orden }, lista)
end

local mio: any = { tiene = {}, puesto = {} }
local tipoVisto = "r"
local cajas: (tipo: string, sale: any?) -> ()
function cajas(tipo: string, sale: any?)
	tipoVisto = tipo
	local T = (Catalogo.Tipos :: any)[tipo]
	limpia(`Caja: {T.nombre}`)
	local f = renglon(46)
	for i, k in { "r", "g", "m", "v" } do
		local q = (Catalogo.Tipos :: any)[k]
		boton(q.nombre, { Position = UDim2.new((i - 1) / 4, 0, 0, 3), Size = UDim2.new(1 / 4, -8, 0, 40), TextSize = 18, BackgroundColor3 = if k == tipo then AMA else PAPEL }, f, function()
			cajas(k)
		end)
	end
	if sale then
		for _, s in sale.sale do
			local c = Catalogo.Cosas[s.id]
			local R = Catalogo.Rarezas[c.rareza]
			local g = renglon(44, R.color)
			borde(g)
			local l = texto(`  {R.nombre}: {c.nombre}{if s.repetida then `  (repetido, +${R.regresa})` else "  ¡NUEVO!"}`, 26, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = if c.rareza == 7 then PAPEL else TINTA }, g)
			l.TextTransparency = 1
			TweenService:Create(l, TweenInfo.new(0.35), { TextTransparency = 0 }):Play()
		end
	end
	local g = renglon(52)
	for i, n in Config.Caja.porVez do
		boton(`Abrir {n} · ${n * Config.Caja.precio}`, { Name = `Abrir{n}`, Position = UDim2.fromOffset((i - 1) * 206, 4), Size = UDim2.fromOffset(196, 44), BackgroundColor3 = AMA }, g, function()
			local ok, r = Pide:InvokeServer("abre", tipoVisto, n)
			if ok then
				mio.tiene, mio.puesto = r.tiene, r.puesto
				cajas(tipoVisto, r)
			else
				avisa(r)
			end
		end)
	end
	parrafo(`{T.texto}. Solo cambian cómo te ves, nunca dan ventaja, y se pagan con dinero que ganas jugando. Probabilidad de cada cosa (redondeada; la suma exacta es 100 %):`)
	for r, L in Catalogo.Listas[tipo] do
		local R = Catalogo.Rarezas[r]
		for _, c in L do
			local tiene = mio.tiene[c.id]
			local h = renglon(38, R.color)
			borde(h, 2)
			texto(`  {R.nombre} · {c.nombre}`, 21, { Size = UDim2.new(1, -200, 1, 0), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = if r == 7 then PAPEL else TINTA }, h)
			texto(string.format("%.3f %%", Catalogo.probabilidad(c.id)), 21, { Position = UDim2.new(1, -200, 0, 0), Size = UDim2.fromOffset(86, 38), TextColor3 = if r == 7 then PAPEL else TINTA }, h)
			if tiene then
				local puesto = mio.puesto[c.tipo] == c.id
				boton(if puesto then "Quitar" else "Poner", { Position = UDim2.new(1, -106, 0, 4), Size = UDim2.fromOffset(98, 30), TextSize = 19, BackgroundColor3 = if puesto then AMA else PAPEL }, h, function()
					local ok, q = Pide:InvokeServer("pon", c.id)
					if ok then
						mio.tiene, mio.puesto = q.tiene, q.puesto
						cajas(tipoVisto)
					else
						avisa(q)
					end
				end)
			end
		end
	end
end

local function bandos()
	limpia("¿De qué lado estás?")
	for n, b in Config.Bandos :: any do
		local g = renglon(76, BrickColor.new(b.color).Color)
		borde(g)
		texto(`  {if n == "Policias" then "Policías" else n}`, 34, { Size = UDim2.new(1, -150, 0, 40), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = PAPEL }, g)
		texto(`   {b.lema}`, 18, { Font = Enum.Font.GothamMedium, Position = UDim2.fromOffset(0, 40), Size = UDim2.new(1, -150, 0, 28), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = PAPEL }, g)
		boton("Entrar", { Position = UDim2.new(1, -132, 0, 18), Size = UDim2.fromOffset(118, 40) }, g, function()
			local ok, e = Pide:InvokeServer("bando", n)
			if ok then
				panel.Visible = false
			else
				avisa(e)
			end
		end)
	end
	parrafo("Cambiar es gratis; después hay que esperar 5 minutos.")
end

-- ---------- nivel y rango ----------
local function miChamba(): (string, any)
	for k, C in Config.Chambas :: any do
		if yo.Team and yo.Team.Name == C.bando and not C.extra then
			return k, C
		end
	end
	return "Repartidor", Config.Chambas.Repartidor
end
local function barra(padre: Instance, parte: number, props: { [string]: any })
	local f = crea("Frame", { BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, nil)
	for k, v in props do
		f[k] = v
	end
	borde(f, 2)
	f.Parent = padre
	return crea("Frame", { Name = "Lleno", Size = UDim2.fromScale(math.clamp(parte, 0, 1), 1), BackgroundColor3 = AMA, BorderSizePixel = 0 }, f)
end
local function parteNivel(): (number, number)
	local p, n = (yo:GetAttribute("Puntos") or 0) :: number, (yo:GetAttribute("Nivel") or 1) :: number
	local a, b = Progreso.pide(n), Progreso.pide(n + 1)
	return n, if n >= Config.Progreso.nivelMax then 1 else (p - a) / (b - a)
end
local function rangos()
	limpia("Nivel y rangos")
	local n, parte = parteNivel()
	local g = renglon(58, Color3.new(1, 1, 1))
	borde(g)
	texto(`  Nivel de ciudad {n}`, 28, { Size = UDim2.new(1, 0, 0, 34), TextXAlignment = Enum.TextXAlignment.Left }, g)
	barra(g, parte, { Position = UDim2.new(0, 12, 0, 38), Size = UDim2.new(1, -24, 0, 12) })
	parrafo("Sube con todo lo que haces. Abre el doble salto en el 8, el gancho en el 18, el cable largo en el 35 y el segundo gancho en el 60. Cada chamba tiene además su propio rango, que se conserva aunque cambies de bando:")
	for k, C in Config.Chambas :: any do
		local p = (yo:GetAttribute("Puntos" .. k) or 0) :: number
		local r = Progreso.rango(p)
		local L = Config.Progreso.rangos
		local h = renglon(84, BrickColor.new((Config.Bandos :: any)[C.bando].color).Color)
		borde(h)
		texto(`  {C.nombre}: {C.rangos[r]}`, 28, { Size = UDim2.new(1, -60, 0, 36), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = PAPEL }, h)
		texto(`{r}/5`, 26, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 0), Size = UDim2.fromOffset(50, 36), TextColor3 = PAPEL }, h)
		local sig = if L[r + 1] then `Faltan {L[r + 1] - p} puntos para {C.rangos[r + 1]}` else "Rango más alto"
		texto(`   {C.como}. {sig}.`, 16, { Font = Enum.Font.GothamMedium, Position = UDim2.fromOffset(0, 36), Size = UDim2.new(1, 0, 0, 22), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = PAPEL }, h)
		barra(h, if L[r + 1] then (p - L[r]) / (L[r + 1] - L[r]) else 1, { Position = UDim2.new(0, 12, 0, 64), Size = UDim2.new(1, -24, 0, 12) })
	end
	parrafo(`Cada rango paga {math.floor(Config.Progreso.porRango * 100 + 0.5)} % más. Arrestar a alguien de rango alto también vale más.`)
end
local ficha = boton("", { Name = "Rango", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.fromOffset(330, 38), TextSize = 21, TextYAlignment = Enum.TextYAlignment.Top }, gui, rangos)
local lleno = barra(ficha, 0, { Position = UDim2.new(0, 8, 1, -12), Size = UDim2.new(1, -16, 0, 7) })
local function pintaFicha()
	local n, parte = parteNivel()
	local k, C = miChamba()
	ficha.Text = `Nivel {n} · {C.nombre}: {C.rangos[Progreso.rango((yo:GetAttribute("Puntos" .. k) or 0) :: number)]}`
	lleno.Size = UDim2.fromScale(math.clamp(parte, 0, 1), 1)
end
for _, k in { "Puntos", "Nivel" } do
	yo:GetAttributeChangedSignal(k):Connect(pintaFicha)
end
yo:GetPropertyChangedSignal("Team"):Connect(pintaFicha)
pintaFicha()

local function tienda()
	local _, m = Pide:InvokeServer("mio")
	local habil = if type(m) == "table" then m.habil else {}
	limpia("Habilidades y armas")
	for _, k in { "doble", "gancho", "cable", "par" } do
		local h = (Config.Habil :: any)[k]
		local ya = (k == "gancho" and yo:GetAttribute("TieneGancho")) or (k == "cable" and yo:GetAttribute("CableLargo")) or (k == "doble" and yo:GetAttribute("DobleSalto")) or (k == "par" and yo:GetAttribute("DosGanchos"))
		local g = renglon(56, Color3.new(1, 1, 1))
		borde(g)
		texto(`  {h.nombre}`, 28, { Size = UDim2.new(1, -180, 1, 0), TextXAlignment = Enum.TextXAlignment.Left }, g)
		boton(if ya then "Ya lo traes" elseif ((yo:GetAttribute("Nivel") or 1) :: number) < h.nivel then `Nivel {h.nivel}` else `${h.precio}`, { Position = UDim2.new(1, -164, 0, 8), Size = UDim2.fromOffset(150, 40), BackgroundColor3 = if ya then PAPEL else AMA }, g, function()
			if ya then
				return
			end
			local ok, e = Pide:InvokeServer("compra", k)
			if ok then
				tienda()
			else
				avisa(e)
			end
		end)
	end
	parrafo("Armas de juguete: avientan y noquean un momento, nadie sale lastimado. Cada una sirve a distinta distancia.")
	for _, id in { "bat", "chancla", "confeti", "pintura", "lanza" } do
		local c = (Config.Armas :: any)[id]
		local ya = habil["arma_" .. id] or (id == "lanza" and Config.LANZA_PRESTADO)
		local g = renglon(56, Color3.new(1, 1, 1))
		borde(g)
		texto(`  {c.orden}. {c.nombre}`, 28, { Size = UDim2.new(1, -180, 1, 0), TextXAlignment = Enum.TextXAlignment.Left }, g)
		boton(if ya then "Ya la tienes" else `${c.precio}`, { Position = UDim2.new(1, -164, 0, 8), Size = UDim2.fromOffset(150, 40), BackgroundColor3 = if ya then PAPEL else AMA }, g, function()
			if ya then
				return
			end
			local ok, e = Pide:InvokeServer("compraArma", id)
			if ok then
				tienda()
			else
				avisa(e)
			end
		end)
	end
end

boton("Cajas", { Name = "Cajas", Size = UDim2.fromOffset(116, 40), LayoutOrder = 2 }, menu, function()
	local ok, r = Pide:InvokeServer("mio")
	if ok then
		mio.tiene, mio.puesto = r.tiene, r.puesto
	end
	cajas("r")
end)
boton("Bando", { Name = "Bando", Size = UDim2.fromOffset(116, 40), LayoutOrder = 3 }, menu, bandos)
boton("Habilidades", { Name = "Habilidades", Size = UDim2.fromOffset(116, 40), LayoutOrder = 4 }, menu, tienda)
local function retos()
	limpia("Retos")
	local ok, L = Pide:InvokeServer("retos")
	if not ok or type(L) ~= "table" then
		return parrafo("Todavía se está cargando tu partida.")
	end
	parrafo("Cada uno paga una sola vez.")
	for _, r in L do
		local g = renglon(62, if r.listo then AMA else Color3.new(1, 1, 1))
		borde(g, 2)
		texto(`  {r.nombre}`, 24, { Size = UDim2.new(1, -120, 0, 28), TextXAlignment = Enum.TextXAlignment.Left }, g)
		texto(if r.listo then "¡Listo!" else `${r.premio}`, 24, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 0), Size = UDim2.fromOffset(100, 28) }, g)
		texto(`   {r.descripcion} · {math.min(math.floor(r.avance), r.meta)}/{r.meta}`, 15, { Font = Enum.Font.GothamMedium, Position = UDim2.fromOffset(0, 27), Size = UDim2.new(1, 0, 0, 20), TextXAlignment = Enum.TextXAlignment.Left }, g)
		barra(g, r.avance / r.meta, { Position = UDim2.new(0, 12, 1, -12), Size = UDim2.new(1, -24, 0, 7) })
	end
end
boton("Retos", { Name = "Retos", Size = UDim2.fromOffset(100, 40), LayoutOrder = 5 }, menu, retos)
task.delay(4, function()
	avisa("Q: gancho · 1 a 6: armas · Mayús: correr · E: autos y paquetes")
end)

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
local Mallas = require(Compartido:WaitForChild("Mallas"))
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
local menu = crea("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -12), Size = UDim2.fromOffset(740, 42), BackgroundTransparency = 1, Name = "Menu" }, gui)
crea("UIListLayout", { Padding = UDim.new(0, 9), FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }, menu)
local dinero = texto("$0", 30, { Size = UDim2.fromOffset(116, 40), BackgroundTransparency = 0, BackgroundColor3 = AMA, LayoutOrder = 1 }, menu)
borde(dinero)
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
local estado = texto("", 24, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -64), Size = UDim2.fromOffset(460, 40), BackgroundTransparency = 0, BackgroundColor3 = ROJO, TextColor3 = PAPEL, Visible = false }, gui)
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
	estado.Text = if p then `En galeras: {p} s · barrotes flojos {yo:GetAttribute("Barrotes") or 0} de 5` elseif b then `Llevas ${b} de botín: busca la bodega` else ""
end
yo:GetAttributeChangedSignal("Preso"):Connect(refresca)
yo:GetAttributeChangedSignal("Botin"):Connect(refresca)
yo:GetAttributeChangedSignal("Barrotes"):Connect(refresca)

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
local ORDEN = { "r", "g", "m", "v" }
local CAJA = {
	r = { color = Color3.fromHex("e8792b"), muestra = { "r70", "r60", "r50" } },
	g = { color = Color3.fromHex("2b9fc5"), muestra = { "g70", "g60", "g50" } },
	m = { color = Color3.fromHex("5fae3e"), muestra = { "m70", "m60", "m50" } },
	v = { color = Color3.fromHex("a24bc0"), muestra = { "v60", "v50", "v40" } },
} :: { [string]: { color: Color3, muestra: { string } } }

-- foto en 3D de una cosa. Las mallas se arman una vez y después solo se copian
local fotos: { [string]: ViewportFrame } = {}
local function foto(id: string, padre: Instance, props: { [string]: any })
	local v = crea("ViewportFrame", { BackgroundTransparency = 1, Ambient = Color3.fromHex("c9c4d0"), LightColor = Color3.fromHex("fff4dc"), LightDirection = Vector3.new(-0.6, -1, -0.8) }, nil)
	for k, q in props do
		v[k] = q
	end
	v.Parent = padre
	task.spawn(function()
		local ya = fotos[id]
		if not ya then
			local cosa = Catalogo.Cosas[id]
			if not cosa then
				return
			end
			local h = Mallas.modelo(if cosa.tipo == "m" then `{id}_cuerpo` elseif cosa.tipo == "v" then "auto_sedan" else cosa.modelo or "garra")
			if not h then
				return
			end
			local w = Instance.new("ViewportFrame")
			local lo, hi = Vector3.one * 1e9, Vector3.one * -1e9
			for k, base in { fijo = h.fijo, tinte = h.tinte } :: { [string]: MeshPart? } do
				if base then
					local p = base:Clone()
					local en = (base:GetAttribute("Centro") :: Vector3?) or Vector3.zero
					p.CFrame, p.Anchored = CFrame.new(en), true
					p.Color = if k == "tinte" then cosa.tinte or cosa.color or Color3.new(1, 1, 1) else Color3.new(1, 1, 1)
					lo, hi = lo:Min(en - p.Size / 2), hi:Max(en + p.Size / 2)
					p.Parent = w
				end
			end
			if cosa.tipo == "g" and cosa.color then
				-- un tramo de cable con su color
				local t = Instance.new("Part")
				t.Size, t.Color, t.Material = Vector3.new(0.03, 0.03, 0.3), cosa.color, Enum.Material.Neon
				t.CFrame, t.Anchored = CFrame.new(0, 0, hi.Z + 0.15), true
				t.Parent = w
				hi = hi:Max(Vector3.new(hi.X, hi.Y, hi.Z + 0.3))
			end
			local medio, r = (lo + hi) / 2, (hi - lo).Magnitude / 2
			local cam = Instance.new("Camera")
			cam.FieldOfView = 32
			cam.CFrame = CFrame.lookAt(medio + Vector3.new(0.62, 0.42, -1).Unit * r * 3.5, medio)
			cam.Parent = w
			w.CurrentCamera = cam
			fotos[id] = w
			ya = w
		end
		if ya and v.Parent then
			for _, o in ya:GetChildren() do
				local q = o:Clone()
				q.Parent = v
				if q:IsA("Camera") then
					v.CurrentCamera = q
				end
			end
		end
	end)
	return v
end
local function tarjeta(id: string, props: { [string]: any }, padre: Instance, conFoto: boolean?): Frame
	local cosa = Catalogo.Cosas[id]
	local R = Catalogo.Rarezas[cosa.rareza]
	local f = crea("Frame", { BackgroundColor3 = R.color, BorderSizePixel = 0 }, nil)
	for k, q in props do
		f[k] = q
	end
	borde(f, 3)
	crea("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.new(0.62, 0.6, 0.7)) }, f)
	f.Parent = padre
	if conFoto ~= false then
		foto(id, f, { Size = UDim2.new(1, -8, 1, -30), Position = UDim2.fromOffset(4, 4) })
	end
	local l = texto(cosa.nombre, 17, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 26), BackgroundTransparency = 0, BackgroundColor3 = TINTA, TextColor3 = if cosa.rareza == 7 then Color3.fromHex("c9a8ff") else R.color, TextScaled = true }, f)
	crea("UITextSizeConstraint", { MaxTextSize = 18, MinTextSize = 8 }, l)
	crea("UIPadding", { PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4) }, l)
	return f
end

-- ---------- ruleta ----------
local azar = Random.new()
local function cualquiera(tipo: string): string
	local L = Catalogo.Listas[tipo][Catalogo.rarezaDe(azar:NextInteger(1, 10000))]
	return L[azar:NextInteger(1, #L)].id
end
local girando = false
local function ruleta(tipo: string, r: any, alTerminar: () -> ())
	girando = true
	local n = #r.sale
	local telon = crea("TextButton", { Name = "Ruleta", Text = "", AutoButtonColor = false, Size = UDim2.new(1, 0, 1, 120), Position = UDim2.fromOffset(0, -60), BackgroundColor3 = TINTA, BackgroundTransparency = 0.12, BorderSizePixel = 0, ZIndex = 20 }, gui)
	local H = math.clamp((gui.AbsoluteSize.Y - 150) / n, 62, 150) - 10
	local ANCHO, PASO = H * 1.05, H * 1.05 + 10
	local CUANTAS, CAE = if n > 1 then 26 else 44, if n > 1 then 22 else 38
	local titulo2 = texto("¡A ver qué sale!", 44, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 66), Size = UDim2.fromOffset(600, 52), TextColor3 = AMA, ZIndex = 21 }, telon)
	crea("UIStroke", { Thickness = 3, Color = TINTA }, titulo2)
	local arriba = 60 + math.max(64, (gui.AbsoluteSize.Y - n * (H + 10)) / 2)
	local tiras, giros = {}, {}
	for i, q in r.sale do
		local ventana = crea("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, arriba + (i - 1) * (H + 10)), Size = UDim2.new(0.86, 0, 0, H), BackgroundColor3 = Color3.fromHex("2c2533"), BorderSizePixel = 0, ClipsDescendants = true, ZIndex = 21 }, telon)
		borde(ventana, 3, AMA)
		local tira = crea("Frame", { Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.fromOffset(CUANTAS * PASO, H), BackgroundTransparency = 1, ZIndex = 21 }, ventana)
		for k = 1, CUANTAS do
			local id = if k == CAE then q.id else cualquiera(tipo)
			local t = tarjeta(id, { Name = tostring(k), Position = UDim2.fromOffset((k - 1) * PASO, 5), Size = UDim2.fromOffset(ANCHO, H - 10), ZIndex = 21 }, tira)
			crea("UIScale", {}, t)
		end
		-- la aguja del centro
		crea("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.new(0, 5, 1, 0), BackgroundColor3 = ROJO, BorderSizePixel = 0, ZIndex = 23 }, ventana)
		-- no siempre cae justo a la mitad de la tarjeta
		local x = -((CAE - 1) * PASO + ANCHO / 2 + azar:NextNumber(-0.36, 0.36) * ANCHO)
		local g = TweenService:Create(tira, TweenInfo.new((if n > 1 then 2.6 + i * 0.55 else 5.2), Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Position = UDim2.new(0.5, x, 0, 0) })
		tiras[i], giros[i] = { tira = tira, x = x, ventana = ventana }, g
	end
	-- un toque se salta el giro
	local salta = false
	telon.Activated:Connect(function()
		salta = true
	end)
	task.wait(0.25)
	for _, g in giros do
		g:Play()
	end
	local t0, dura = os.clock(), if n > 1 then 2.6 + n * 0.55 else 5.2
	local listo: { [number]: boolean } = {}
	local mejor = 1
	while os.clock() - t0 < dura and not salta do
		RunService.Heartbeat:Wait()
		for i, g in giros do
			if not listo[i] and g.PlaybackState == Enum.PlaybackState.Completed then
				listo[i] = true
				local e = tiras[i].tira:FindFirstChild(tostring(CAE))
				local u = e and e:FindFirstChildOfClass("UIScale")
				if u then
					TweenService:Create(u, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1.06 }):Play()
				end
			end
		end
	end
	for i, g in giros do
		g:Cancel()
		tiras[i].tira.Position = UDim2.new(0.5, tiras[i].x, 0, 0)
	end
	for i, q in r.sale do
		if Catalogo.Cosas[q.id].rareza > Catalogo.Cosas[r.sale[mejor].id].rareza then
			mejor = i
		end
	end
	task.wait(if n > 1 then 0.7 else 0.35)
	-- el premio: destello del color de su rareza y la tarjeta en grande
	local q = r.sale[mejor]
	local cosa = Catalogo.Cosas[q.id]
	local R = Catalogo.Rarezas[cosa.rareza]
	for _, e in tiras do
		e.ventana.Visible = n > 1
	end
	if n == 1 then
		local rayos = crea("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(10, 10), BackgroundTransparency = 1, ZIndex = 21 }, telon)
		for k = 0, 11 do
			crea("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(1500, 34), Rotation = k * 15, BackgroundColor3 = R.color, BackgroundTransparency = 0.72, BorderSizePixel = 0, ZIndex = 21 }, rayos)
		end
		TweenService:Create(rayos, TweenInfo.new(9, Enum.EasingStyle.Linear), { Rotation = 90 }):Play()
		local lado = math.min(300, gui.AbsoluteSize.Y - 260)
		local t = tarjeta(q.id, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(lado, lado), ZIndex = 24 }, telon)
		local u = crea("UIScale", { Scale = 0.2 }, t)
		TweenService:Create(u, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
	titulo2.Text = if n > 1 then `Lo mejor: {cosa.nombre} ({R.nombre})` else `¡{R.nombre}!`
	titulo2.TextColor3 = if cosa.rareza == 7 then Color3.fromHex("c9a8ff") else R.color
	local pie = if r.regresa > 0 then `Repetidos: te regresan ${r.regresa}` else "¡Nuevo en tu inventario!"
	texto(pie .. "   ·   toca para seguir", 24, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -76), Size = UDim2.fromOffset(640, 34), TextColor3 = PAPEL, ZIndex = 24 }, telon)
	salta = false
	local t1 = os.clock()
	while not salta and os.clock() - t1 < 12 do
		task.wait()
	end
	telon:Destroy()
	girando = false
	alTerminar()
end

-- ---------- tienda de cajas ----------
local function cajas(tipo: string)
	tipoVisto = tipo
	local T = (Catalogo.Tipos :: any)[tipo]
	limpia("Cajas sorpresa")
	local f = renglon(168)
	for i, k in ORDEN do
		local q, C = (Catalogo.Tipos :: any)[k], CAJA[k]
		local b = boton("", { Name = "Caja_" .. k, Position = UDim2.new((i - 1) / 4, 3, 0, 5), Size = UDim2.new(1 / 4, -10, 1, -10), BackgroundColor3 = C.color }, f, function()
			cajas(k)
		end)
		crea("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), if k == tipo then Color3.new(0.85, 0.85, 0.85) else Color3.new(0.45, 0.43, 0.5)) }, b)
		foto(C.muestra[1], b, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.02), Size = UDim2.new(0.9, 0, 0.72, 0) })
		local l = texto(q.nombre, 20, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 0, BackgroundColor3 = if k == tipo then AMA else TINTA, TextColor3 = if k == tipo then TINTA else PAPEL, TextWrapped = true, TextScaled = true }, b)
		crea("UITextSizeConstraint", { MaxTextSize = 20, MinTextSize = 9 }, l)
	end
	local g = renglon(56)
	for i, n in Config.Caja.porVez do
		boton(`Abrir {n} · ${n * Config.Caja.precio}`, { Name = `Abrir{n}`, Position = UDim2.new((i - 1) / 2, 3, 0, 4), Size = UDim2.new(1 / 2, -10, 0, 48), TextSize = 28, BackgroundColor3 = AMA }, g, function()
			if girando then
				return
			end
			local ok, r = Pide:InvokeServer("abre", tipoVisto, n)
			if ok then
				mio.tiene, mio.puesto = r.tiene, r.puesto
				ruleta(tipoVisto, r, function()
					if panel.Visible then
						cajas(tipoVisto)
					end
				end)
			else
				avisa(r)
			end
		end)
	end
	parrafo(`{T.texto}. Solo cambian cómo te ves, nunca dan ventaja, y se pagan con dinero que ganas jugando. Lo que puede salir y su probabilidad (redondeada; la suma exacta es 100 %):`)
	for r, L in Catalogo.Listas[tipo] do
		local R = Catalogo.Rarezas[r]
		for _, c in L do
			local h = renglon(30, R.color)
			borde(h, 2)
			local col = if r == 7 then PAPEL else TINTA
			texto(`  {R.nombre} · {c.nombre}{if mio.tiene[c.id] then "  ✔" else ""}`, 19, { Size = UDim2.new(1, -110, 1, 0), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = col }, h)
			texto(string.format("%.3f %%", Catalogo.probabilidad(c.id)), 19, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 0), Size = UDim2.fromOffset(96, 30), TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = col }, h)
		end
	end
end

-- ---------- inventario ----------
local function inventario()
	limpia("Tu inventario")
	local total, tengo = 0, 0
	for _ in Catalogo.Cosas do
		total += 1
	end
	for id in mio.tiene do
		tengo += if Catalogo.Cosas[id] then 1 else 0
	end
	parrafo(`Tienes {tengo} de {total}. Toca una cosa para ponértela o quitártela.`)
	for _, k in ORDEN do
		local L = {}
		for _, porRareza in Catalogo.Listas[k] do
			for _, c in porRareza do
				if mio.tiene[c.id] then
					table.insert(L, c)
				end
			end
		end
		table.sort(L, function(a, b)
			return if a.rareza ~= b.rareza then a.rareza > b.rareza else a.id < b.id
		end)
		orden += 1
		texto((Catalogo.Tipos :: any)[k].nombre, 27, { Size = UDim2.new(1, 0, 0, 32), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = ROJO, LayoutOrder = orden }, lista)
		if #L == 0 then
			parrafo("Todavía nada. Sale en su caja.")
			continue
		end
		orden += 1
		local r = crea("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = orden }, lista)
		crea("UIGridLayout", { CellSize = UDim2.fromOffset(122, 128), CellPadding = UDim2.fromOffset(11, 11), SortOrder = Enum.SortOrder.LayoutOrder }, r)
		crea("UIPadding", { PaddingLeft = UDim.new(0, 3), PaddingTop = UDim.new(0, 3), PaddingBottom = UDim.new(0, 5) }, r)
		for i, c in L do
			local puesto = mio.puesto[k] == c.id
			local t = tarjeta(c.id, { LayoutOrder = i, Name = c.id }, r)
			if puesto then
				texto("PUESTO", 17, { Position = UDim2.fromOffset(4, 4), Size = UDim2.fromOffset(58, 20), BackgroundTransparency = 0, BackgroundColor3 = AMA, ZIndex = 7 }, t)
			end
			local b = crea("TextButton", { Text = "", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 8 }, t)
			b.Activated:Connect(function()
				local ok, q = Pide:InvokeServer("pon", c.id)
				if ok then
					mio.tiene, mio.puesto = q.tiene, q.puesto
					local alto = lista.CanvasPosition
					inventario()
					lista.CanvasPosition = alto
				else
					avisa(q)
				end
			end)
		end
	end
end

local function bandos()
	limpia("¿De qué lado estás?")
	for _, n in { "Civiles", "Barrio", "Policias" } do
		local b = (Config.Bandos :: any)[n]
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
	for _, b in { "Civiles", "Barrio", "Policias" } do
		local v = (yo:GetAttribute("Fama" .. b) or 0) :: number
		local q = renglon(50, Color3.new(1, 1, 1))
		borde(q, 2)
		texto(`  {Config.Fama.nombres[b]}: {v} de 100`, 22, { Size = UDim2.new(1, -150, 0, 30), TextXAlignment = Enum.TextXAlignment.Left }, q)
		texto(`+{math.floor(v / Config.Fama.porCada) * math.floor(Config.Fama.paga * 100 + 0.5)} % de paga`, 18, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 0), Size = UDim2.fromOffset(140, 30), TextXAlignment = Enum.TextXAlignment.Right }, q)
		local l = barra(q, v / 100, { Position = UDim2.new(0, 12, 0, 33), Size = UDim2.new(1, -24, 0, 9) })
		l.BackgroundColor3 = BrickColor.new((Config.Bandos :: any)[b].color).Color
	end
	parrafo("La fama de cada bando sube con sus chambas y baja si te arrestan.")
	local CH = {}
	for k, C in Config.Chambas :: any do
		table.insert(CH, { k = k, C = C, o = (if yo.Team and yo.Team.Name == C.bando then "0" else "1" .. C.bando) .. (if C.extra then "1" else "0") .. C.nombre })
	end
	table.sort(CH, function(a, b)
		return a.o < b.o
	end)
	for _, z in CH do
		local k, C = z.k, z.C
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
	limpia("Tienda")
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
	parrafo("Turbo (Mayús en cualquier vehículo). Los niveles sirven para todos los que manejes.")
	for _, k in { "ni", "re" } do
		local M = (Config.Mejoras :: any)[k]
		local n = (yo:GetAttribute("Mejora_" .. k) or 0) :: number
		local precio = Config.Turbo.precios[n + 1]
		local g = renglon(56, Color3.new(1, 1, 1))
		borde(g)
		texto(`  {M.nombre}`, 25, { Size = UDim2.new(1, -180, 0, 32), TextXAlignment = Enum.TextXAlignment.Left }, g)
		for i = 1, #Config.Turbo.precios do
			local q = crea("Frame", { Position = UDim2.fromOffset(12 + (i - 1) * 32, 36), Size = UDim2.fromOffset(26, 11), BackgroundColor3 = if i <= n then AMA else Color3.fromHex("c9c4bc"), BorderSizePixel = 0 }, g)
			borde(q, 2)
		end
		boton(if precio then `${precio}` else "Al máximo", { Position = UDim2.new(1, -164, 0, 8), Size = UDim2.fromOffset(150, 40), BackgroundColor3 = if precio then AMA else PAPEL }, g, function()
			if not precio then
				return
			end
			local ok, e = Pide:InvokeServer("mejora", k)
			if ok then
				local alto = lista.CanvasPosition
				tienda()
				lista.CanvasPosition = alto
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

local function conLoMio(f: () -> ())
	local ok, r = Pide:InvokeServer("mio")
	if ok then
		mio.tiene, mio.puesto = r.tiene, r.puesto
	end
	f()
end
boton("🎁 Cajas", { Name = "Cajas", Size = UDim2.fromOffset(100, 40), LayoutOrder = 2 }, menu, function()
	conLoMio(function()
		cajas(tipoVisto)
	end)
end)
boton("🎒 Inventario", { Name = "Inventario", Size = UDim2.fromOffset(134, 40), LayoutOrder = 2 }, menu, function()
	conLoMio(inventario)
end)
boton("🚩 Bando", { Name = "Bando", Size = UDim2.fromOffset(116, 40), LayoutOrder = 3 }, menu, bandos)
boton("⚡ Tienda", { Name = "Habilidades", Size = UDim2.fromOffset(116, 40), LayoutOrder = 4 }, menu, tienda)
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
boton("⭐ Retos", { Name = "Retos", Size = UDim2.fromOffset(100, 40), LayoutOrder = 5 }, menu, retos)
task.delay(4, function()
	avisa("E: gancho (mantenla) · Q: rodar o barrerse · F: subirse y tomar cosas · Espacio al caer: cobija · 1 a 6: armas · Mayús: correr o turbo")
end)

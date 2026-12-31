--!strict
-- El letrero al entrar a una zona y la tarjeta del tutorial. El servidor decide las dos cosas (servidor/Zonas):
-- aquí solo se leen los atributos "Zona" y "Tutorial".
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local TextChatService = game:GetService("TextChatService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Tutorial = require(Compartido:WaitForChild("Tutorial"))
local Pide = ReplicatedStorage:WaitForChild("Remotos"):WaitForChild("Pide") :: RemoteFunction
local yo = Players.LocalPlayer

local TINTA, PAPEL, AMA, ROJO = Color3.fromHex("1b1620"), Color3.fromHex("f6ecd2"), Color3.fromHex("f7c531"), Color3.fromHex("e2442f")
local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.ZIndexBehavior = "Zonas", false, Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = -1 -- los paneles de Interfaz van encima
gui.Parent = yo:WaitForChild("PlayerGui")

local function crea(clase: string, props: { [string]: any }, padre: Instance?): any
	local o = Instance.new(clase)
	for k, v in props do
		(o :: any)[k] = v
	end
	o.Parent = padre
	return o
end
local function borde(o: Instance, g: number, c: Color3)
	crea("UIStroke", { Thickness = g, Color = c, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o)
end

-- ---------- letrero de zona ----------
local LEMA: { [string]: string } = {
	["Plaza segura"] = "Aquí nadie se pega",
	["Luna Parc"] = "Aquí está la caja fuerte",
	["Bodega"] = "Aquí se entrega el botín",
	["Comandancia"] = "Casa de los policías",
}
local FUERA = -340
local letrero = crea("Frame", { Name = "Letrero", Position = UDim2.fromOffset(FUERA, 8), Size = UDim2.fromOffset(230, 56), Rotation = -2, BackgroundColor3 = TINTA, BorderSizePixel = 0, Visible = false }, gui)
borde(letrero, 3, AMA)
local franja = crea("Frame", { Size = UDim2.new(0, 7, 1, 0), BackgroundColor3 = AMA, BorderSizePixel = 0 }, letrero)
local nombre = crea("TextLabel", { Position = UDim2.fromOffset(16, 3), Size = UDim2.new(1, -24, 0, 32), BackgroundTransparency = 1, Font = Enum.Font.Bangers, TextColor3 = AMA, TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left, Text = "" }, letrero)
crea("UITextSizeConstraint", { MaxTextSize = 32, MinTextSize = 12 }, nombre)
local lema = crea("TextLabel", { Position = UDim2.fromOffset(16, 35), Size = UDim2.new(1, -24, 0, 16), BackgroundTransparency = 1, Font = Enum.Font.GothamMedium, TextColor3 = PAPEL, TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left, Text = "" }, letrero)
crea("UITextSizeConstraint", { MaxTextSize = 14, MinTextSize = 8 }, lema)

-- en computadora el chat ocupa esa esquina y siempre se dibuja encima: si está abierto, el letrero va debajo de él
local function alto(): number
	local abajo = 0
	pcall(function()
		if not StarterGui:GetCoreGuiEnabled(Enum.CoreGuiType.Chat) then
			return
		end
		local sabe, abierto = pcall(function()
			return StarterGui:GetCore("ChatActive")
		end)
		if sabe and abierto == false then
			return
		end
		for _, k in { "ChatWindowConfiguration", "ChatInputBarConfiguration" } do
			local q = TextChatService:FindFirstChildOfClass(k) :: any
			if q and q.Enabled and q.AbsoluteSize.Y > 0 then
				abajo = math.max(abajo, q.AbsolutePosition.Y + q.AbsoluteSize.Y)
			end
		end
	end)
	return if abajo > 0 then math.min(abajo + 12, gui.AbsoluteSize.Y * 0.55) else 8
end

local turno = 0
local visto: { [string]: number } = {}
local function entra()
	local z = yo:GetAttribute("Zona")
	if type(z) ~= "string" or z == "" then
		return
	end
	local ya = os.clock()
	if ya - (visto[z] or -1e9) < 10 then
		return -- caminar por la orilla no lo repite
	end
	visto[z] = ya
	turno += 1
	local n = turno
	local y = alto()
	-- la ficha de nivel mide 330 y va al centro: el letrero cabe a su izquierda
	local ancho = math.clamp((gui.AbsoluteSize.X - 330) / 2 - 30, 120, 290)
	local color = if z == "Bodega" then ROJO else AMA
	franja.BackgroundColor3 = color
	nombre.Text, lema.Text = z, LEMA[z] or ""
	letrero.Size = UDim2.fromOffset(ancho, 56)
	letrero.Position, letrero.Visible = UDim2.fromOffset(FUERA, y), true
	TweenService:Create(letrero, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.fromOffset(14, y) }):Play()
	task.delay(2.8, function()
		if n ~= turno then
			return
		end
		TweenService:Create(letrero, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = UDim2.fromOffset(FUERA, y) }):Play()
		task.wait(0.35)
		if n == turno then
			letrero.Visible = false
		end
	end)
end
yo:GetAttributeChangedSignal("Zona"):Connect(entra)
task.spawn(entra)

-- ---------- tarjeta del tutorial ----------
-- Active = false: en pantalla táctil, el dedo que mueve al personaje pasa a través de la tarjeta
local tarjeta = crea("Frame", { Name = "Tutorial", AnchorPoint = Vector2.new(0, 1), Size = UDim2.fromOffset(270, 88), BackgroundColor3 = PAPEL, BorderSizePixel = 0, Active = false, Visible = false }, gui)
borde(tarjeta, 3, TINTA)
local que = crea("TextLabel", { Position = UDim2.fromOffset(9, 5), Size = UDim2.new(1, -18, 1, -40), BackgroundTransparency = 1, Font = Enum.Font.GothamMedium, TextColor3 = TINTA, TextScaled = true, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Text = "" }, tarjeta)
crea("UITextSizeConstraint", { MaxTextSize = 17, MinTextSize = 9 }, que)
local saltar = crea("TextButton", { Name = "Saltar", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 9, 1, -7), Size = UDim2.fromOffset(136, 26), BackgroundColor3 = AMA, BorderSizePixel = 0, Font = Enum.Font.Bangers, TextSize = 18, TextColor3 = TINTA, Text = "Saltar tutorial" }, tarjeta)
borde(saltar, 2, TINTA)

local function acomoda()
	local w = gui.AbsoluteSize.X
	if (w - 600) / 2 >= 270 + 24 then
		tarjeta.Position, tarjeta.Size = UDim2.new(0, 14, 1, -12), UDim2.fromOffset(270, 88)
	else
		-- pantalla angosta: arriba del menú y del letrero del botín, a la izquierda del botón de la fianza
		tarjeta.Position, tarjeta.Size = UDim2.new(0, 14, 1, -112), UDim2.fromOffset(math.clamp((w - 230) / 2 - 28, 150, 250), 88)
	end
end

local function pinta()
	local n = yo:GetAttribute("Tutorial")
	local paso = if type(n) == "number" then Tutorial.lista[n] else nil
	tarjeta.Visible = paso ~= nil
	if not paso then
		return
	end
	local tactil = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	local t = if tactil then paso.tactil else paso.teclado
	if paso.id == "entrega" and yo:GetAttribute("Destino") == nil then
		t = Tutorial.sinPaquete
	elseif paso.id == "alto" and not yo:GetAttribute("TieneGancho") then
		t = Tutorial.sinGancho
	end
	que.Text = `Paso {n} de {#Tutorial.lista}: {t}`
end

local pidiendo = false
saltar.Activated:Connect(function()
	if pidiendo then
		return
	end
	pidiendo = true
	-- si se pudo, el servidor quita el atributo y la tarjeta se va sola
	pcall(function()
		Pide:InvokeServer("tutorial")
	end)
	pidiendo = false
end)
for _, k in { "Tutorial", "TieneGancho" } do
	yo:GetAttributeChangedSignal(k):Connect(pinta)
end
-- al entregar, el destino se quita un momento antes de que cambie el paso: se espera para no decir que se perdió
yo:GetAttributeChangedSignal("Destino"):Connect(function()
	task.delay(0.6, pinta)
end)
for _, k in { "KeyboardEnabled", "TouchEnabled" } do
	UserInputService:GetPropertyChangedSignal(k):Connect(pinta)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(acomoda)
acomoda()
pinta()

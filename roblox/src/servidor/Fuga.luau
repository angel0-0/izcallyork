--!strict
-- Fugarse de galeras: aflojar los barrotes de la ventana mientras el custodio no voltea. Si te ve, te suben la pena.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.Compartido.Config)
local Zona = require(ReplicatedStorage.Compartido.Zona)
local Buscado = require(script.Parent.Buscado)
local Robos = require(script.Parent.Robos)
local Aviso: RemoteEvent = ReplicatedStorage.Remotos.Aviso

local BARROTES, CASTIGO = 5, 6
local Fuga = {}
local lleva: { [Player]: number } = {}
local empezo: { [Player]: number } = {}
local viendo, volteo = false, 0 -- volteo: cuándo empezó a ver
local azar = Random.new()

local function olvida(j: Player)
	lleva[j] = nil
	j:SetAttribute("Barrotes", nil)
end
function Fuga.sale(j: Player)
	lleva[j], empezo[j] = nil, nil
end

local function afloja(j: Player, v: BasePart)
	local c = j.Character
	local r = c and c:FindFirstChild("HumanoidRootPart")
	-- el aviso lo dispara el teléfono: aquí se revisa el tiempo que lo mantuvo y qué tan cerca está
	local t = os.clock() - (empezo[j] or 0)
	empezo[j] = nil
	if not Robos.preso(j) or t < 0.8 or t > 20 or not r or not r:IsA("BasePart") or (r.Position - v.Position).Magnitude > 16 then
		return
	end
	-- cuenta si volteó en cualquier momento mientras aflojaba, con un respiro de medio segundo
	if viendo and os.clock() - volteo > 0.5 then
		Robos.castiga(j, CASTIGO)
		olvida(j)
		Aviso:FireClient(j, `¡Te vio el custodio! {CASTIGO} segundos más y vuelve a apretar los barrotes.`)
		return
	end
	local n = (lleva[j] or 0) + 1
	lleva[j] = n
	j:SetAttribute("Barrotes", n)
	if n >= BARROTES then
		olvida(j)
		Robos.fuga(j)
	else
		Aviso:FireClient(j, `Barrote flojo: {n} de {BARROTES}`)
	end
end

function Fuga.inicia()
	local v = Workspace:FindFirstChild("VentanaGaleras", true)
	local pr = v and v:FindFirstChildOfClass("ProximityPrompt")
	if not v or not v:IsA("BasePart") or not pr then
		warn("Fuga: no está la ventana de galeras")
		return
	end
	pr.PromptButtonHoldBegan:Connect(function(j)
		empezo[j] = os.clock()
	end)
	pr.Triggered:Connect(function(j)
		afloja(j, v)
	end)
	-- el custodio, del otro lado de los barrotes
	local lugar = Zona.galeras * CFrame.new(0, -0.6, 4.5 * Config.E)
	local m, _, r = Buscado.figura(lugar)
	m.Name = "Custodio"
	r.Anchored = true
	local letra = m:FindFirstChildWhichIsA("TextLabel", true)
	m.Parent = Workspace
	local function voltea(si: boolean, texto: string, color: string)
		viendo, volteo = si, os.clock()
		-- la cárcel queda hacia -z: de frente ve adentro, de espaldas no
		r.CFrame = lugar * CFrame.Angles(0, if si then 0 else math.pi, 0)
		if letra then
			letra.Text, letra.BackgroundColor3 = texto, Color3.fromHex(color)
		end
	end
	Players.PlayerRemoving:Connect(Fuga.sale)
	task.spawn(function()
		while true do
			voltea(false, "Distraído", "3f7a3a")
			task.wait(azar:NextNumber(3.5, 6))
			if letra then
				letra.Text, letra.BackgroundColor3 = "¿Mmm?", Color3.fromHex("c98a1a") -- avisa antes de voltear
			end
			task.wait(0.7)
			voltea(true, "¡Te ve!", "b3261e")
			task.wait(azar:NextNumber(1.8, 3))
			for j in lleva do
				if not Robos.preso(j) then
					olvida(j)
				end
			end
		end
	end)
end

return Fuga

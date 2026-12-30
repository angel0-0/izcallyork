--!strict
-- Arma en cada teléfono las mallas hechas en Blender, con los datos que ya vienen en el lugar. No sube nada a la cuenta.
-- Solo lo usan los scripts de cliente: lo que se crea aquí no se comparte por la red.
local AssetService = game:GetService("AssetService")
local EncodingService = game:GetService("EncodingService")
local Modelos = script.Parent:WaitForChild("Modelos")
local Mallas = {}

export type Hecha = { fijo: MeshPart?, tinte: MeshPart? }
local hechas: { [string]: Hecha } = {}

-- grupo: { color, vértices (int16, 1/escala m), triángulos (uint16) } en base64
local function malla(grupos: { any }, escala: number): MeshPart?
	if #grupos == 0 then
		return nil
	end
	local em = AssetService:CreateEditableMesh()
	if not em then
		return nil
	end
	-- primero la caja que la envuelve: los vértices se guardan ya centrados, porque la malla conserva su origen al cambiar de tamaño
	local lo, hi, V = Vector3.one * 1e9, Vector3.one * -1e9, {}
	for i, g in grupos do
		local pv = EncodingService:Base64Decode(buffer.fromstring(g[2]))
		V[i] = table.create(buffer.len(pv) // 6)
		for v = 0, buffer.len(pv) // 6 - 1 do
			local q = Vector3.new(buffer.readi16(pv, v * 6), buffer.readi16(pv, v * 6 + 2), buffer.readi16(pv, v * 6 + 4)) / escala
			lo, hi = lo:Min(q), hi:Max(q)
			V[i][v + 1] = q
		end
	end
	local medio = (lo + hi) / 2
	for i, g in grupos do
		local pi = EncodingService:Base64Decode(buffer.fromstring(g[3]))
		local col = em:AddColor(Color3.fromHex(g[1]), 1)
		local ids = {}
		for v, q in V[i] do
			ids[v - 1] = em:AddVertex(q - medio)
		end
		for f = 0, buffer.len(pi) // 6 - 1 do
			local a, b, c = ids[buffer.readu16(pi, f * 6)], ids[buffer.readu16(pi, f * 6 + 2)], ids[buffer.readu16(pi, f * 6 + 4)]
			local cara = em:AddTriangle(a, b, c)
			em:SetFaceColors(cara, { col, col, col })
		end
		if i % 4 == 0 then
			task.wait()
		end
	end
	-- ya no cambia: se vuelve contenido fijo para gastar menos memoria
	local r, contenido = AssetService:CreateDataModelContentAsync(Content.fromObject(em))
	local p
	if r == Enum.CreateContentResult.Success then
		p = AssetService:CreateMeshPartAsync(contenido, { CollisionFidelity = Enum.CollisionFidelity.Box })
		em:Destroy()
	else
		p = AssetService:CreateMeshPartAsync(Content.fromObject(em), { CollisionFidelity = Enum.CollisionFidelity.Box })
	end
	p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = false, false, false, true
	p.Material = Enum.Material.SmoothPlastic
	p.DoubleSided = true
	p:SetAttribute("Centro", medio) -- la parte queda centrada en su caja: aquí se guarda dónde iba
	return p
end

local cola = false
function Mallas.modelo(nombre: string): Hecha?
	while cola do
		task.wait()
	end
	local ya = hechas[nombre]
	if ya then
		return ya
	end
	local m = Modelos:FindFirstChild(nombre)
	if not m or not m:IsA("ModuleScript") then
		return nil
	end
	cola = true
	local ok, r = pcall(function(): Hecha
		local d = (require)(m) :: any
		return { fijo = malla(d.fijo, d.escala), tinte = malla(d.tinte, d.escala) }
	end)
	cola = false
	if ok then
		hechas[nombre] = r
		return r
	end
	warn("No se pudo armar", nombre, r)
	return nil
end

-- pone una copia pegada a una parte; esc convierte metros del modelo a studs. El centro de la malla se conserva
function Mallas.pega(h: Hecha, a: BasePart, esc: number, desde: CFrame, tinte: Color3?, dentro: Instance)
	for k, base in { fijo = h.fijo, tinte = h.tinte } :: { [string]: MeshPart? } do
		if not base then
			continue
		end
		local p = base:Clone()
		local centro = (base:GetAttribute("Centro") :: Vector3?) or Vector3.zero
		p.Size = base.Size * esc
		p.Color = if k == "tinte" and tinte then tinte else Color3.new(1, 1, 1)
		local w = Instance.new("Weld")
		w.Part0, w.Part1 = a, p
		w.C0 = desde * CFrame.new(centro * esc)
		w.Parent = p
		p.Parent = dentro
	end
end

-- una mascota completa sobre su base: cuerpo y cuatro patas. Regresa las patas para moverlas, o nil si ya no hace falta
export type Pata = { w: Weld, base: CFrame, fase: number }
function Mallas.animal(id: string, base: BasePart, esc: number, sigue: () -> boolean): { Pata }?
	local P = ((require)(script.Parent:WaitForChild("Patas")) :: any)[id]
	local cu, de, tr = Mallas.modelo(id .. "_cuerpo"), Mallas.modelo(id .. "_del"), Mallas.modelo(id .. "_tra")
	if not P or not cu or not de or not tr or not sigue() then
		return nil
	end
	local patas: { Pata } = {}
	Mallas.pega(cu, base, esc, CFrame.identity, nil, base)
	for k, h in { del = de, tra = tr } :: { [string]: Hecha } do
		for _, l in { -1, 1 } do
			local q = P[k]
			local caja = Instance.new("Model")
			local en = CFrame.new(Vector3.new(q.X * l, q.Y, q.Z) * esc)
			Mallas.pega(h, base, esc, en, nil, caja)
			for _, w in caja:GetDescendants() do
				if w:IsA("Weld") then
					-- trote: se mueven juntas las patas cruzadas
					table.insert(patas, { w = w, base = en, fase = if (k == "del") == (l == 1) then 0 else math.pi })
					w:SetAttribute("Centro", en:ToObjectSpace(w.C0))
				end
			end
			caja.Parent = base
		end
	end
	return patas
end

return Mallas

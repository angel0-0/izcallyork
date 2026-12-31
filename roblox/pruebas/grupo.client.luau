-- Pareja de grupo.server.luau y armas.server.luau: la persona simulada ataca hacia donde diga el atributo "Apunta"
local yo = game:GetService("Players").LocalPlayer
local Arma = game:GetService("ReplicatedStorage"):WaitForChild("Remotos"):WaitForChild("Arma")
yo:GetAttributeChangedSignal("Apunta"):Connect(function()
	local d = yo:GetAttribute("Apunta")
	if d then
		Arma:FireServer("dispara", d)
	else
		Arma:FireServer("suelta")
	end
end)

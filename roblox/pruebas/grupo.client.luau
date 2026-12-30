local yo = game:GetService("Players").LocalPlayer
yo:GetAttributeChangedSignal("Apunta"):Connect(function() local d = yo:GetAttribute("Apunta") if d then game.ReplicatedStorage.Remotos.Arma:FireServer("dispara", d) end end)

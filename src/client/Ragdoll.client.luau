-- Lado cliente del ragdoll: el personaje local es físico del cliente, así que aquí
-- se cambia el estado del Humanoid y se aplica el impulso (sin giros al azar: caída limpia).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nombres = require(ReplicatedStorage:WaitForChild("Compartido"):WaitForChild("Nombres"))

local jugador = Players.LocalPlayer

local function conectar(char: Model)
	local hum = char:WaitForChild("Humanoid") :: Humanoid
	local raiz = char:WaitForChild("HumanoidRootPart") :: BasePart

	char:GetAttributeChangedSignal(Nombres.AtributoRagdoll):Connect(function()
		if char:GetAttribute(Nombres.AtributoRagdoll) then
			hum:SetStateEnabled(Enum.HumanoidStateType.GettingUp, false)
			hum:ChangeState(Enum.HumanoidStateType.Physics)
			local impulso = char:GetAttribute(Nombres.AtributoImpulso)
			if typeof(impulso) == "Vector3" and impulso.Magnitude > 0 then
				-- A todo el cuerpo: con las articulaciones en modo fuerza cada miembro es su propio
				-- ensamble, y si solo se empuja la raíz, brazos y piernas la frenan.
				for _, p in char:GetDescendants() do
					if p:IsA("BasePart") then p.AssemblyLinearVelocity = impulso end
				end
			end
		else
			hum:SetStateEnabled(Enum.HumanoidStateType.GettingUp, true)
			hum:ChangeState(Enum.HumanoidStateType.GettingUp)
		end
	end)

	-- Caída fuerte: al aterrizar muy rápido, pide tumbarse (el servidor decide).
	local remTirarse = ReplicatedStorage:WaitForChild(Nombres.CarpetaRemotos):WaitForChild(Nombres.RemotoTirarse) :: RemoteEvent
	local velMax = 0
	hum.StateChanged:Connect(function(_, nuevo)
		if nuevo == Enum.HumanoidStateType.Freefall then
			velMax = 0
			while hum:GetState() == Enum.HumanoidStateType.Freefall do
				velMax = math.max(velMax, -raiz.AssemblyLinearVelocity.Y)
				task.wait()
			end
		elseif nuevo == Enum.HumanoidStateType.Landed and velMax > 0 then
			remTirarse:FireServer("caida", velMax)
			velMax = 0
		end
	end)
end

jugador.CharacterAdded:Connect(conectar)
if jugador.Character then task.spawn(conectar, jugador.Character) end

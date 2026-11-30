-- Lado cliente del ragdoll: el personaje local es físico del cliente, así que aquí
-- se cambia el estado del Humanoid y se aplica el impulso con un giro para que se vea gracioso.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nombres = require(ReplicatedStorage:WaitForChild("Compartido"):WaitForChild("Nombres"))

local jugador = Players.LocalPlayer
local rng = Random.new()

local function conectar(char: Model)
	local hum = char:WaitForChild("Humanoid") :: Humanoid
	local raiz = char:WaitForChild("HumanoidRootPart") :: BasePart

	char:GetAttributeChangedSignal(Nombres.AtributoRagdoll):Connect(function()
		if char:GetAttribute(Nombres.AtributoRagdoll) then
			hum:SetStateEnabled(Enum.HumanoidStateType.GettingUp, false)
			hum:ChangeState(Enum.HumanoidStateType.Physics)
			local impulso = char:GetAttribute(Nombres.AtributoImpulso)
			if typeof(impulso) == "Vector3" and impulso.Magnitude > 0 then
				raiz.AssemblyLinearVelocity = impulso
				raiz.AssemblyAngularVelocity = Vector3.new(rng:NextNumber(-8, 8), rng:NextNumber(-6, 6), rng:NextNumber(-8, 8))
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

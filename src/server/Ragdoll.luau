-- Ragdoll propio: al tumbar a alguien se sueltan las articulaciones (Motor6D o, en el
-- avatar nuevo, AnimationConstraint) y quedan unidas por rótulas con límites, así el
-- cuerpo cae flojo como muñeco de trapo.
-- El servidor arma las rótulas y apaga los motores; el cliente dueño del personaje
-- pone el Humanoid en estado Physics y aplica el impulso (ver Ragdoll.client.luau).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Nombres = require(Compartido:WaitForChild("Nombres"))
local Config = require(Compartido:WaitForChild("Config"))

local Ragdoll = {}

local RAIZ = { Root = true, RootJoint = true } -- la unión con HumanoidRootPart se queda (la cámara la sigue)

local function prepararPersonaje(char: Model)
	local hum = char:WaitForChild("Humanoid", 10) :: Humanoid?
	if not hum then return end
	hum.BreakJointsOnDeath = false
	hum.RequiresNeck = false

	for _, m in char:GetDescendants() do
		if m:IsA("Motor6D") and not RAIZ[m.Name] and m.Part0 and m.Part1 then
			local a0 = Instance.new("Attachment")
			a0.Name = "RagA_" .. m.Name
			a0.CFrame = m.C0
			a0.Parent = m.Part0
			local a1 = Instance.new("Attachment")
			a1.Name = "RagB_" .. m.Name
			a1.CFrame = m.C1
			a1.Parent = m.Part1
			local r = Instance.new("BallSocketConstraint")
			r.Name = "RagRotula_" .. m.Name
			r.Attachment0 = a0
			r.Attachment1 = a1
			r.LimitsEnabled = true
			r.UpperAngle = if m.Name:find("Neck") then 20 else 40
			r.TwistLimitsEnabled = true
			r.TwistLowerAngle = -20
			r.TwistUpperAngle = 20
			r.Enabled = false
			r.Parent = m.Parent
		end
	end
end

local function partesQueChocan(char: Model): { BasePart }
	local lista = {}
	for _, p in char:GetChildren() do
		if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then table.insert(lista, p) end
	end
	return lista
end

local tokens: { [Model]: number } = {}

local function aplicar(char: Model, activo: boolean)
	for _, d in char:GetDescendants() do
		if d:IsA("AnimationConstraint") and not RAIZ[d.Name] then
			-- Avatar nuevo: en vez de apagar la articulación, pasa a modo fuerza (IsKinematic=false)
			-- con poco torque. El cuerpo cae flojo pero conserva la forma: ragdoll limpio, no fideo.
			if activo then
				if d:GetAttribute("TorqueOrig") == nil then d:SetAttribute("TorqueOrig", d.MaxTorque) end
				d.MaxTorque = if d.Name:find("Neck") then Config.RagdollTorque * 0.6 else Config.RagdollTorque
				d.IsKinematic = false
			else
				d.IsKinematic = true
				local t = d:GetAttribute("TorqueOrig")
				if t ~= nil then d.MaxTorque = t end
			end
		elseif d:IsA("Motor6D") and not RAIZ[d.Name] then
			-- Avatar clásico: se apaga el motor y el miembro queda colgando de la rótula RagRotula_.
			d.Enabled = not activo
		elseif d:IsA("BallSocketConstraint") and d.Name:sub(1, 10) == "RagRotula_" then
			d.Enabled = activo
			d.MaxFrictionTorque = Config.RagdollFriccion
		elseif d:IsA("BallSocketConstraint") then
			-- Rótulas que trae el avatar nuevo: límites más cortos mientras está tumbado,
			-- para que caiga limpio y no como fideo. Al levantarse se restauran.
			if activo then
				if d:GetAttribute("LimOrig") == nil then
					d:SetAttribute("LimOrig", d.LimitsEnabled)
					d:SetAttribute("AngOrig", d.UpperAngle)
					d:SetAttribute("TwistOrig", d.TwistLimitsEnabled)
				end
				if d:GetAttribute("FricOrig") == nil then d:SetAttribute("FricOrig", d.MaxFrictionTorque) end
				d.MaxFrictionTorque = Config.RagdollFriccion
				d.LimitsEnabled = true
				d.UpperAngle = if d.Name:find("Neck") then 20 else 40
				d.TwistLimitsEnabled = true
				d.TwistLowerAngle = -20
				d.TwistUpperAngle = 20
			elseif d:GetAttribute("LimOrig") ~= nil then
				d.LimitsEnabled = d:GetAttribute("LimOrig")
				d.UpperAngle = d:GetAttribute("AngOrig")
				d.TwistLimitsEnabled = d:GetAttribute("TwistOrig")
				local fr = d:GetAttribute("FricOrig")
				if fr ~= nil then d.MaxFrictionTorque = fr end
			end
		end
	end
	for _, p in partesQueChocan(char) do
		if activo then
			if p:GetAttribute("ColisionOriginal") == nil then p:SetAttribute("ColisionOriginal", p.CanCollide) end
			p.CanCollide = true
		elseif p:GetAttribute("ColisionOriginal") ~= nil then
			p.CanCollide = p:GetAttribute("ColisionOriginal")
		end
	end
	char:SetAttribute(Nombres.AtributoRagdoll, activo)
end

function Ragdoll.estaTumbado(char: Model?): boolean
	return char ~= nil and char:GetAttribute(Nombres.AtributoRagdoll) == true
end

-- Tumba al personaje `duracion` segundos con un empujón `impulso` (studs/s).
function Ragdoll.tumbar(char: Model, duracion: number, impulso: Vector3?)
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return end
	local token = (tokens[char] or 0) + 1
	tokens[char] = token
	char:SetAttribute(Nombres.AtributoImpulso, impulso or Vector3.zero)
	aplicar(char, true)
	-- Muñecos (sin jugador): el servidor es dueño de su física, así que el estado y el
	-- impulso se aplican aquí en vez de en Ragdoll.client.luau.
	local esMuneco = Players:GetPlayerFromCharacter(char) == nil
	local raiz = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if esMuneco then
		hum:SetStateEnabled(Enum.HumanoidStateType.GettingUp, false)
		hum:ChangeState(Enum.HumanoidStateType.Physics)
		if raiz and impulso then
			for _, p in char:GetDescendants() do
				if p:IsA("BasePart") then p.AssemblyLinearVelocity = impulso end
			end
		end
	end
	task.delay(duracion, function()
		if tokens[char] ~= token or not char.Parent then return end
		local h = char:FindFirstChildOfClass("Humanoid")
		if h and h.Health > 0 then
			aplicar(char, false)
			if esMuneco then
				h:SetStateEnabled(Enum.HumanoidStateType.GettingUp, true)
				h:ChangeState(Enum.HumanoidStateType.GettingUp)
			end
		end
	end)
end

-- Prepara un modelo con Humanoid que no es jugador (muñeco de entrenamiento).
function Ragdoll.prepararMuneco(char: Model)
	prepararPersonaje(char)
	char:SetAttribute(Nombres.AtributoRagdoll, false)
end

local function alAparecer(char: Model)
	prepararPersonaje(char)
	char:SetAttribute(Nombres.AtributoRagdoll, false)
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.Died:Connect(function() aplicar(char, true) end) -- al morir, cae flojo
	end
end

Players.PlayerAdded:Connect(function(j) j.CharacterAdded:Connect(alAparecer) end)
for _, j in Players:GetPlayers() do
	j.CharacterAdded:Connect(alAparecer)
	if j.Character then task.spawn(alAparecer, j.Character) end
end

return Ragdoll

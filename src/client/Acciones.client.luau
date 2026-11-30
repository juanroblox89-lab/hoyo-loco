-- Empujar (E) y tirarse (R) con carga: mantén la tecla (o el botón en celular) para cargar
-- y suelta para hacerlo. Un toque es flojo (con R casi te caes en el lugar); cargado a tope,
-- el empujón o el clavado salen mucho más fuertes.
-- Mientras cargas, el personaje toma una pose (agacharse para tirarse, echar los brazos
-- atrás para empujar). Las poses se hacen por código sobre Transform de cada articulación
-- en PreSimulation, como recomienda Roblox para AnimationConstraint; así no dependemos de
-- animaciones subidas y se ajustan aquí mismo. Todos ven la pose: el servidor la copia a
-- atributos del personaje.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Nombres = require(Compartido:WaitForChild("Nombres"))
local remotos = ReplicatedStorage:WaitForChild(Nombres.CarpetaRemotos)
local remEmpujar = remotos:WaitForChild(Nombres.RemotoEmpujar) :: RemoteEvent
local remTirarse = remotos:WaitForChild(Nombres.RemotoTirarse) :: RemoteEvent
local remCarga = remotos:WaitForChild(Nombres.RemotoCarga) :: UnreliableRemoteEvent

local jugador = Players.LocalPlayer

-- ── Carga local ─────────────────────────────────────────────────────────────
local tipoCarga: string? = nil -- "Empujar" | "Tirarse"
local inicioCarga = 0
local ultimoEnvio = 0
local velocidadAntes: number? = nil
local alturaAntes: number? = nil

local function cargaActual(): number
	if not tipoCarga then return 0 end
	return math.clamp((os.clock() - inicioCarga) / Config.CargaTiempo, 0, 1)
end

local function humanoide(): Humanoid?
	local c = jugador.Character
	return c and c:FindFirstChildOfClass("Humanoid")
end

local function puedeCargar(): boolean
	local c = jugador.Character
	local hum = humanoide()
	return c ~= nil and hum ~= nil and hum.Health > 0 and c:GetAttribute(Nombres.AtributoRagdoll) ~= true
end

local function empezarCarga(tipo: string)
	if tipoCarga or not puedeCargar() then return end
	tipoCarga = tipo
	inicioCarga = os.clock()
	local hum = humanoide()
	if hum then
		velocidadAntes = hum.WalkSpeed
		alturaAntes = hum.HipHeight
		hum.WalkSpeed = hum.WalkSpeed * 0.35 -- cargando te mueves lento
	end
	remCarga:FireServer(tipo, 0)
end

local function terminarCarga(tipo: string)
	if tipoCarga ~= tipo then return end
	local carga = cargaActual()
	tipoCarga = nil
	local hum = humanoide()
	if hum then
		if velocidadAntes then hum.WalkSpeed = velocidadAntes end
		if alturaAntes then hum.HipHeight = alturaAntes end
	end
	velocidadAntes, alturaAntes = nil, nil
	remCarga:FireServer(nil)
	if not puedeCargar() then return end
	if tipo == "Empujar" then
		remEmpujar:FireServer(carga)
	else
		remTirarse:FireServer("manual", carga)
	end
end

-- Si te tumban mientras cargas, se cancela.
local function cancelar()
	if not tipoCarga then return end
	local hum = humanoide()
	if hum then
		if velocidadAntes then hum.WalkSpeed = velocidadAntes end
		if alturaAntes then hum.HipHeight = alturaAntes end
	end
	tipoCarga, velocidadAntes, alturaAntes = nil, nil, nil
	remCarga:FireServer(nil)
end

local TECLAS = {
	[Enum.KeyCode.E] = "Empujar",
	[Enum.KeyCode.ButtonX] = "Empujar",
	[Enum.KeyCode.R] = "Tirarse",
	[Enum.KeyCode.ButtonY] = "Tirarse",
}
UserInputService.InputBegan:Connect(function(input, procesado)
	if procesado then return end
	local tipo = TECLAS[input.KeyCode]
	if tipo then empezarCarga(tipo) end
end)
UserInputService.InputEnded:Connect(function(input)
	local tipo = TECLAS[input.KeyCode]
	if tipo then terminarCarga(tipo) end
end)

-- Botones de celular (los crea Control.client.luau)
task.spawn(function()
	local gui = jugador:WaitForChild("PlayerGui"):WaitForChild("HoyoLocoUI")
	for nombre, tipo in { BotonEmpujar = "Empujar", BotonTirarse = "Tirarse" } do
		local b = gui:WaitForChild(nombre) :: TextButton
		b.MouseButton1Down:Connect(function() empezarCarga(tipo) end)
		b.MouseButton1Up:Connect(function() terminarCarga(tipo) end)
	end
end)

-- Barrita de carga sobre la cabeza (solo la tuya)
local barra = Instance.new("BillboardGui")
barra.Name = "BarraCarga"
barra.Size = UDim2.fromOffset(70, 8)
barra.StudsOffset = Vector3.new(0, 3.4, 0)
barra.AlwaysOnTop = true
barra.Enabled = false
local fondo = Instance.new("Frame")
fondo.Size = UDim2.fromScale(1, 1)
fondo.BackgroundColor3 = Color3.fromRGB(25, 25, 28)
fondo.BackgroundTransparency = 0.25
fondo.BorderSizePixel = 0
fondo.Parent = barra
Instance.new("UICorner", fondo).CornerRadius = UDim.new(1, 0)
local relleno = Instance.new("Frame")
relleno.Size = UDim2.fromScale(0, 1)
relleno.BackgroundColor3 = Color3.new(1, 1, 1)
relleno.BorderSizePixel = 0
relleno.Parent = fondo
Instance.new("UICorner", relleno).CornerRadius = UDim.new(1, 0)
barra.Parent = jugador:WaitForChild("PlayerGui")

-- ── Poses ───────────────────────────────────────────────────────────────────
-- Ángulos en radianes sobre el eje X de cada articulación R15:
-- cadera +: muslo adelante · rodilla -: pierna atrás · cintura -: torso adelante · hombro -: brazo atrás.
type Pose = { [string]: CFrame }

local function poseTirarse(c: number, t: number): Pose
	local temblor = if c >= 1 then math.sin(t * 60) * 0.03 else 0 -- a tope tiembla un poco: "¡ya!"
	return {
		Waist = CFrame.Angles(-0.55 * c + temblor, 0, 0),
		Neck = CFrame.Angles(0.35 * c, 0, 0),
		LeftHip = CFrame.Angles(0.9 * c, 0, 0),
		RightHip = CFrame.Angles(0.9 * c, 0, 0),
		LeftKnee = CFrame.Angles(-1.3 * c, 0, 0),
		RightKnee = CFrame.Angles(-1.3 * c, 0, 0),
		LeftShoulder = CFrame.Angles(-1.1 * c, 0, -0.2 * c),
		RightShoulder = CFrame.Angles(-1.1 * c, 0, 0.2 * c),
	}
end

local function poseEmpujar(c: number, t: number): Pose
	local temblor = if c >= 1 then math.sin(t * 55) * 0.04 else 0
	return {
		Waist = CFrame.Angles(0.15 * c, 0.5 * c + temblor, 0), -- se echa atrás y gira
		LeftShoulder = CFrame.Angles(-0.9 * c, 0, 0),
		RightShoulder = CFrame.Angles(-1.2 * c, 0, 0),
		LeftElbow = CFrame.Angles(1.0 * c, 0, 0),
		RightElbow = CFrame.Angles(1.2 * c, 0, 0),
		LeftHip = CFrame.Angles(0.25 * c, 0, 0), -- un pie adelante
		RightKnee = CFrame.Angles(-0.35 * c, 0, 0),
	}
end

-- Golpe de brazos al soltar el empujón (0,25 s)
local function poseGolpe(k: number): Pose -- k: 1 al empezar, 0 al terminar
	local a = math.sin(k * math.pi) -- sube y baja
	return {
		Waist = CFrame.Angles(-0.35 * a, -0.25 * a, 0),
		LeftShoulder = CFrame.Angles(1.5 * a, 0, 0),
		RightShoulder = CFrame.Angles(1.5 * a, 0, 0),
		LeftElbow = CFrame.Angles(0, 0, 0),
		RightElbow = CFrame.Angles(0, 0, 0),
	}
end

-- Podio: el 1.º salta con los dos brazos arriba, el 2.º saluda, el 3.º aplaude.
local function poseCelebra(puesto: number, t: number): Pose
	if puesto == 1 then
		local s = math.abs(math.sin(t * 6))
		return {
			LeftShoulder = CFrame.Angles(2.8, 0, -0.25 - 0.15 * s),
			RightShoulder = CFrame.Angles(2.8, 0, 0.25 + 0.15 * s),
			LeftElbow = CFrame.Angles(0.3 * s, 0, 0),
			RightElbow = CFrame.Angles(0.3 * s, 0, 0),
			Waist = CFrame.Angles(0.1 * s, 0, 0),
			Neck = CFrame.Angles(0.25, 0, 0),
		}
	elseif puesto == 2 then
		local s = math.sin(t * 8)
		return {
			RightShoulder = CFrame.Angles(2.6, 0, 0.3 + 0.35 * s),
			RightElbow = CFrame.Angles(0.4, 0, 0),
			Waist = CFrame.Angles(0, 0.15 * s, 0),
		}
	else
		local s = (math.sin(t * 14) + 1) / 2
		return {
			LeftShoulder = CFrame.Angles(1.3, 0, 0.5 * s - 0.1),
			RightShoulder = CFrame.Angles(1.3, 0, -0.5 * s + 0.1),
			LeftElbow = CFrame.Angles(0.6, 0, 0),
			RightElbow = CFrame.Angles(0.6, 0, 0),
		}
	end
end

local function articulaciones(char: Model): { [string]: any }
	local cache = {}
	for _, d in char:GetDescendants() do
		if d:IsA("AnimationConstraint") or d:IsA("Motor6D") then cache[d.Name] = d end
	end
	return cache
end

local cacheArt: { [Model]: { [string]: any } } = {}

local function aplicarPose(char: Model, pose: Pose)
	local art = cacheArt[char]
	if not art then
		art = articulaciones(char)
		cacheArt[char] = art
		char.Destroying:Connect(function() cacheArt[char] = nil end)
	end
	for nombre, cf in pose do
		local j = art[nombre]
		if j and j.Parent then j.Transform = cf * j.Transform end
	end
end

RunService.PreSimulation:Connect(function()
	local t = os.clock()
	local ahoraServidor = workspace:GetServerTimeNow()

	-- Tu carga (local, sin esperar al servidor)
	local mio = jugador.Character
	if tipoCarga and mio and mio:GetAttribute(Nombres.AtributoRagdoll) == true then cancelar() end
	local c = cargaActual()
	if tipoCarga and mio then
		local hum = humanoide()
		if tipoCarga == "Tirarse" and hum and alturaAntes then
			hum.HipHeight = alturaAntes - 0.9 * c -- se agacha de verdad
		end
		if t - ultimoEnvio > 0.1 then
			ultimoEnvio = t
			remCarga:FireServer(tipoCarga, c)
		end
		local cabeza = mio:FindFirstChild("Head")
		barra.Adornee = cabeza
		barra.Enabled = cabeza ~= nil
		relleno.Size = UDim2.fromScale(c, 1)
		relleno.BackgroundColor3 = if c >= 1 then Color3.fromRGB(255, 209, 72) else Color3.new(1, 1, 1)
	else
		barra.Enabled = false
	end

	for _, p in Players:GetPlayers() do
		local char = p.Character
		if not char or char:GetAttribute(Nombres.AtributoRagdoll) == true then continue end
		local tipo, valor
		if p == jugador then
			tipo, valor = tipoCarga, c
		else
			tipo, valor = char:GetAttribute(Nombres.AtributoCargaTipo), char:GetAttribute(Nombres.AtributoCargaValor) or 0
		end
		if tipo == "Tirarse" then
			aplicarPose(char, poseTirarse(valor, t))
		elseif tipo == "Empujar" then
			aplicarPose(char, poseEmpujar(valor, t))
		end
		local celebra = char:GetAttribute(Nombres.AtributoCelebra)
		if typeof(celebra) == "number" then
			aplicarPose(char, poseCelebra(celebra, t))
		end
		local hasta = char:GetAttribute(Nombres.AtributoEmpujeHasta)
		if typeof(hasta) == "number" and ahoraServidor < hasta then
			aplicarPose(char, poseGolpe((hasta - ahoraServidor) / 0.25))
		end
	end
end)

jugador.CharacterAdded:Connect(function()
	tipoCarga, velocidadAntes, alturaAntes = nil, nil, nil
end)

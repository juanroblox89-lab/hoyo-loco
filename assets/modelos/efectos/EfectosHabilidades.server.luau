-- VFX de cliente: no concede objetos, no aplica empujes y no modifica la física.
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
if not RunService:IsClient() then return end

local compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(compartido:WaitForChild("Config"))
local Nombres = require(compartido:WaitForChild("Nombres"))
local bolas = workspace:WaitForChild(Nombres.CarpetaBolas)
local estado = ReplicatedStorage:WaitForChild(Nombres.CarpetaRemotos):WaitForChild(Nombres.RemotoEstado)
local rgb = Color3.fromRGB
local brillo = "rbxasset://textures/particles/sparkles_main.dds"
local humo = "rbxasset://textures/particles/smoke_main.dds"
local ondaActual

local function pieza(nombre, tinte, material)
	local p = Instance.new("Part")
	p.Name = nombre
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Color = tinte
	p.Material = material
	return p
end

local function emisor(padre, textura, tinte, inicial)
	local p = Instance.new("ParticleEmitter")
	p.Enabled = false
	p.Texture = textura
	p.Color = tinte
	p.LightInfluence = 0.3
	p.Lifetime = NumberRange.new(0.28, 0.55)
	p.Speed = NumberRange.new(1.6, 3.2)
	p.SpreadAngle = Vector2.new(180, 180)
	p.Size = NumberSequence.new(inicial, 0)
	p.Transparency = NumberSequence.new(0.12, 1)
	p.Parent = padre
	return p
end

local function vestirHumo(nube)
	if not nube:IsA("BasePart") or nube.Name ~= "Humo" or nube.CanCollide then return end
	local n = emisor(nube, humo, ColorSequence.new(rgb(158, 141, 188), rgb(234, 225, 246)), 4)
	n.Shape = Enum.ParticleEmitterShape.Sphere
	n.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
	n.Lifetime = NumberRange.new(0.7, 1.25)
	n.Speed = NumberRange.new(0.6, 1.8)
	n.Rotation = NumberRange.new(-180, 180)
	n.RotSpeed = NumberRange.new(-30, 30)
	n.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 2.1), NumberSequenceKeypoint.new(0.5, 5), NumberSequenceKeypoint.new(1, 5.8)})
	n.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.42), NumberSequenceKeypoint.new(0.65, 0.63), NumberSequenceKeypoint.new(1, 1)})
	n.Rate = 9
	n.Enabled = true
	n:Emit(13)
end

local function vestirHielo(hielo)
	if not hielo:IsA("BasePart") or hielo.Name ~= "Hielo" then return end
	local bola = hielo.Parent
	if not bola or not bola:IsA("BasePart") or bola.Parent ~= bolas then return end
	local n = emisor(hielo, brillo, ColorSequence.new(rgb(229, 252, 255), rgb(91, 199, 255)), 0.34)
	n.LightEmission = 0.7
	n.Rate = 8
	n.Enabled = true
	n:Emit(12)
	local borde = Instance.new("SelectionBox")
	borde.Adornee = hielo
	borde.Color3 = rgb(116, 216, 255)
	borde.LineThickness = 0.035
	borde.SurfaceTransparency = 1
	borde.Parent = hielo
	for i = 1, 5 do
		local a = i / 5 * math.pi * 2
		local cristal = pieza("CristalVisual", if i % 2 == 0 then rgb(92, 196, 255) else rgb(180, 235, 255), Enum.Material.Glass)
		cristal.Transparency = 0.18
		cristal.Size = Vector3.new(0.21, 0.21, 0.21)
		cristal.CFrame = hielo.CFrame * CFrame.Angles(0, a, 0) * CFrame.new(0.67 * hielo.Size.X, -0.23 * hielo.Size.Y, 0) * CFrame.Angles(0, 0, -0.27)
		cristal.Parent = hielo
		TweenService:Create(cristal, TweenInfo.new(0.19, Enum.EasingStyle.Back), { Size = Vector3.new(0.28, 0.64 + i * 0.068, 0.28) }):Play()
	end
end

local function origenDe(datos)
	if typeof(datos.centro) == "Vector3" then return datos.centro end
	local jugador = if typeof(datos.userId) == "number" then Players:GetPlayerByUserId(datos.userId) else nil
	if not jugador and typeof(datos.jugador) == "string" then
		for _, j in Players:GetPlayers() do
			if j.DisplayName ~= datos.jugador then continue end
			if jugador then return nil end -- El nombre visible no identifica si hay dos iguales.
			jugador = j
		end
	end
	local raiz = jugador and jugador.Character and jugador.Character:FindFirstChild("HumanoidRootPart")
	return if raiz and raiz:IsA("BasePart") then raiz.Position else nil
end

local function rafaga(centro)
	if ondaActual then ondaActual:Destroy() end
	local efecto = Instance.new("Folder")
	efecto.Name = "OndaVisualRafaga"
	ondaActual = efecto
	local p0 = centro - Vector3.yAxis * 2.45
	local nPiezas, tramos = 16, {}
	for i = 1, nPiezas do
		local tramo = pieza("Viento", if i % 2 == 0 then rgb(115, 255, 209) else rgb(222, 255, 240), Enum.Material.Neon)
		tramo.Transparency = 1
		tramo.Parent = efecto
		tramos[i] = tramo
	end
	local foco = pieza("CentroViento", rgb(171, 255, 226), Enum.Material.Neon)
	foco.Size, foco.Position, foco.Transparency = Vector3.one * 0.1, centro, 1
	foco.Parent = efecto
	local chispa = emisor(foco, brillo, ColorSequence.new(rgb(229, 255, 243), rgb(111, 255, 207)), 0.46)
	chispa.Speed = NumberRange.new(9, 17)
	efecto.Parent = workspace
	chispa:Emit(16)
	local inicio = os.clock()
	local conexion
	conexion = RunService.PreRender:Connect(function()
		local t = (os.clock() - inicio) / 0.5
		if not efecto.Parent or t >= 1 then
			conexion:Disconnect()
			if ondaActual == efecto then ondaActual = nil end
			efecto:Destroy()
			return
		end
		local r = math.max(0.6, Config.RafagaRadio * (1 - (1 - t) ^ 2))
		local altura = 0.18 + t * 0.48
		for i, tramo in ipairs(tramos) do
			local ang = i / nPiezas * 2 * math.pi
			local punto = p0 + Vector3.new(math.cos(ang) * r, altura, math.sin(ang) * r)
			local tangente = Vector3.new(-math.sin(ang), 0, math.cos(ang))
			tramo.CFrame = CFrame.lookAlong(punto, tangente)
			tramo.Size = Vector3.new(0.19, 0.17, r * 0.39)
			tramo.Transparency = 0.15 + 0.85 * t * t
		end
	end)
	Debris:AddItem(efecto, 0.62)
end

workspace.ChildAdded:Connect(vestirHumo)
for _, hijo in workspace:GetChildren() do vestirHumo(hijo) end
bolas.DescendantAdded:Connect(vestirHielo)
for _, hijo in bolas:GetDescendants() do vestirHielo(hijo) end
estado.OnClientEvent:Connect(function(datos)
	if typeof(datos) ~= "table" then return end
	if datos.fase == "Objeto" and datos.objeto == "Rafaga" then
		local centro = origenDe(datos)
		if centro then rafaga(centro) end
	elseif (datos.fase == "Entre" or datos.fase == "Podio") and ondaActual then
		ondaActual:Destroy()
	end
end)

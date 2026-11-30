-- Efectos solo visuales, en cada cliente (no cargan al servidor ni a la red):
-- · Giro y flote de las cajas de objetos.
-- · Confeti en la copa cuando alguien mete la bola, y un "¡ADENTRO!" grande si fuiste tú.
-- · Temblor corto de cámara cuando te tumban.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Nombres = require(Compartido:WaitForChild("Nombres"))
local remEstado = ReplicatedStorage:WaitForChild(Nombres.CarpetaRemotos):WaitForChild(Nombres.RemotoEstado) :: RemoteEvent

local jugador = Players.LocalPlayer
local camara = workspace.CurrentCamera

-- ── Cajas ──────────────────────────────────────────────────────────────────
local carpetaCajas = workspace:WaitForChild(Nombres.CarpetaCajas)
RunService.RenderStepped:Connect(function()
	local t = os.clock()
	for _, c in carpetaCajas:GetChildren() do
		local base = c:GetAttribute("Base")
		if typeof(base) == "Vector3" and c:IsA("BasePart") then
			c.CFrame = CFrame.new(base + Vector3.new(0, math.sin(t * 2) * 0.25, 0)) * CFrame.Angles(0, t * 1.5, 0)
		end
	end
end)

-- ── Confeti ─────────────────────────────────────────────────────────────────
local function confeti(pos: Vector3)
	local ancla = Instance.new("Part")
	ancla.Anchored = true
	ancla.CanCollide = false
	ancla.CanQuery = false
	ancla.CanTouch = false
	ancla.Transparency = 1
	ancla.Size = Vector3.one
	ancla.Position = pos + Vector3.new(0, 1, 0)
	ancla.Parent = workspace
	local colores = {}
	for i, c in Config.ColoresBola do
		table.insert(colores, ColorSequenceKeypoint.new((i - 1) / math.max(1, #Config.ColoresBola - 1), c))
	end
	local e = Instance.new("ParticleEmitter")
	e.Color = ColorSequence.new(colores)
	e.Size = NumberSequence.new(0.35)
	e.Shape = Enum.ParticleEmitterShape.Sphere
	e.Speed = NumberRange.new(18, 30)
	e.SpreadAngle = Vector2.new(35, 35)
	e.EmissionDirection = Enum.NormalId.Top
	e.Acceleration = Vector3.new(0, -35, 0)
	e.Drag = 1.5
	e.Lifetime = NumberRange.new(1.2, 2)
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-300, 300)
	e.Rate = 0
	e.LightEmission = 0.2
	e.Parent = ancla
	e:Emit(70)
	task.delay(2.5, function() ancla:Destroy() end)
end

local gui = Instance.new("ScreenGui")
gui.Name = "EfectosUI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = jugador:WaitForChild("PlayerGui")
local grande = Instance.new("TextLabel")
grande.AnchorPoint = Vector2.new(0.5, 0.5)
grande.Position = UDim2.fromScale(0.5, 0.38)
grande.Size = UDim2.fromOffset(600, 110)
grande.BackgroundTransparency = 1
grande.Font = Enum.Font.GothamBlack
grande.TextScaled = true
grande.TextColor3 = Color3.fromRGB(255, 209, 72)
grande.TextStrokeTransparency = 0.2
grande.Visible = false
grande.Parent = gui
local escala = Instance.new("UIScale")
escala.Parent = grande

local function cartelGrande(texto: string)
	grande.Text = texto
	grande.Visible = true
	grande.TextTransparency = 0
	escala.Scale = 0.4
	TweenService:Create(escala, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	task.delay(1.3, function()
		if grande.Text ~= texto then return end
		local fin = TweenService:Create(grande, TweenInfo.new(0.3), { TextTransparency = 1 })
		fin:Play()
		fin.Completed:Wait()
		if grande.Text == texto then grande.Visible = false end
	end)
end

local PUESTOS = { "¡PRIMERO!", "¡SEGUNDO!", "¡TERCERO!" }
remEstado.OnClientEvent:Connect(function(e)
	if type(e) ~= "table" or e.fase ~= "Llegada" then return end
	if typeof(e.copa) == "Vector3" then confeti(e.copa) end
	if e.userId == jugador.UserId then
		cartelGrande(PUESTOS[e.puesto] or "¡ADENTRO!")
	end
end)

-- ── Temblor al caer ────────────────────────────────────────────────────────
local function temblor(duracion: number, fuerza: number)
	local hum = jugador.Character and jugador.Character:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	local fin = os.clock() + duracion
	local con
	con = RunService.RenderStepped:Connect(function()
		local resta = fin - os.clock()
		if resta <= 0 or not hum.Parent then
			hum.CameraOffset = Vector3.zero
			con:Disconnect()
			return
		end
		local f = fuerza * (resta / duracion)
		hum.CameraOffset = Vector3.new((math.random() - 0.5) * f, (math.random() - 0.5) * f, 0)
	end)
end

local function alPersonaje(char: Model)
	char:GetAttributeChangedSignal(Nombres.AtributoRagdoll):Connect(function()
		if char:GetAttribute(Nombres.AtributoRagdoll) then temblor(0.35, 0.9) end
	end)
end
jugador.CharacterAdded:Connect(alPersonaje)
if jugador.Character then alPersonaje(jugador.Character) end

-- Para que el temblor no deje la cámara movida si cambia la cámara de modo
camara:GetPropertyChangedSignal("CameraSubject"):Connect(function()
	local hum = jugador.Character and jugador.Character:FindFirstChildOfClass("Humanoid")
	if hum then hum.CameraOffset = Vector3.zero end
end)

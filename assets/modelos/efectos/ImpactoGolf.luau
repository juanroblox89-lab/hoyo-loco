-- Efecto local de contacto: no modifica la bola ni requiere assets externos.
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local ImpactoGolf = {}
local crema = Color3.fromRGB(255, 237, 176)
local coral = Color3.fromRGB(255, 109, 87)

local function lineasDeGolpe(foco, punto, direccion)
	local lateral = Vector3.yAxis:Cross(direccion)
	if lateral.Magnitude < 0.01 then lateral = Vector3.xAxis else lateral = lateral.Unit end
	for i = -2, 2 do
		local rumbo = (direccion * 0.85 + lateral * (i * 0.28) + Vector3.yAxis * (0.28 + math.abs(i) * 0.13)).Unit
		local linea = Instance.new("Part")
		linea.Name = "LineaImpactoGolf"
		linea.Size = Vector3.new(0.085, 0.085, 0.58 + (2 - math.abs(i)) * 0.12)
		linea.CFrame = CFrame.lookAt(punto + rumbo * 0.45, punto + rumbo * 1.45)
		linea.Color = if i % 2 == 0 then crema else coral
		linea.Material = Enum.Material.Neon
		linea.Anchored = true
		linea.CanCollide = false
		linea.CanTouch = false
		linea.CanQuery = false
		linea.CastShadow = false
		linea.Parent = foco
		local final = punto + rumbo * (2.1 - math.abs(i) * 0.14)
		TweenService:Create(linea, TweenInfo.new(0.21, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			CFrame = CFrame.lookAt(final, final + rumbo),
			Size = Vector3.new(0.025, 0.025, 0.34),
			Transparency = 1,
		}):Play()
	end
end

function ImpactoGolf.Mostrar(punto, direccion)
	direccion = if direccion.Magnitude > 0.01 then direccion.Unit else Vector3.zAxis
	local foco = Instance.new("Part")
	foco.Name = "ImpactoGolf"
	foco.Size = Vector3.one * 0.1
	foco.CFrame = CFrame.lookAt(punto, punto + direccion)
	foco.Transparency = 1
	foco.Anchored = true
	foco.CanCollide = false
	foco.CanQuery = false
	foco.CanTouch = false
	foco.CastShadow = false

	local chispas = Instance.new("ParticleEmitter")
	chispas.Enabled = false
	chispas.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	chispas.EmissionDirection = Enum.NormalId.Front
	chispas.SpreadAngle = Vector2.new(42, 44)
	chispas.Color = ColorSequence.new(crema, coral)
	chispas.LightEmission = 0.8
	chispas.Lifetime = NumberRange.new(0.15, 0.31)
	chispas.Speed = NumberRange.new(4, 10)
	chispas.Drag = 5
	chispas.Acceleration = Vector3.new(0, -9, 0)
	chispas.Size = NumberSequence.new(0.34, 0)
	chispas.Transparency = NumberSequence.new(0.05, 1)
	chispas.Parent = foco

	local guia = Instance.new("BillboardGui")
	guia.Size = UDim2.fromScale(3, 3)
	guia.StudsOffsetWorldSpace = Vector3.new(0, 0.10, 0)
	guia.LightInfluence = 0
	guia.MaxDistance = 100
	guia.Parent = foco

	local aro = Instance.new("Frame")
	aro.AnchorPoint = Vector2.new(0.5, 0.5)
	aro.Position = UDim2.fromScale(0.5, 0.5)
	aro.Size = UDim2.fromScale(0.2, 0.2)
	aro.BackgroundTransparency = 1
	aro.Parent = guia
	Instance.new("UICorner", aro).CornerRadius = UDim.new(0.5, 0)
	local borde = Instance.new("UIStroke")
	borde.Color = crema
	borde.Thickness = 2
	borde.Parent = aro

	local flash = Instance.new("Frame")
	flash.AnchorPoint = aro.AnchorPoint
	flash.Position = aro.Position
	flash.Size = UDim2.fromScale(0.27, 0.27)
	flash.BackgroundColor3 = crema
	flash.BorderSizePixel = 0
	flash.Rotation = 45
	flash.Parent = guia
	Instance.new("UICorner", flash).CornerRadius = UDim.new(0.20, 0)

	-- Debris garantiza la limpieza incluso si se cancela un Tween o desaparece el avatar.
	foco.Parent = workspace
	Debris:AddItem(foco, 0.48)
	chispas:Emit(14)
	lineasDeGolpe(foco, punto, direccion)
	local salida = TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(aro, salida, {Size = UDim2.fromScale(0.95, 0.95)}):Play()
	TweenService:Create(borde, salida, {Transparency = 1}):Play()
	TweenService:Create(flash, TweenInfo.new(0.1), {Size = UDim2.fromScale(0.43, 0.43), BackgroundTransparency = 1}):Play()
end

return ImpactoGolf

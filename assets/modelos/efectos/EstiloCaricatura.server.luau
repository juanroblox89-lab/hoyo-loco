-- Capa visual local para el campo gris. No cambia tamaño, material físico ni colisiones.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
if not RunService:IsClient() then return end

local rgb = Color3.fromRGB
local jugador = Players.LocalPlayer
while not jugador do
	Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
	jugador = Players.LocalPlayer
end
local contorno = rgb(43, 35, 61)

Lighting.ClockTime = 14.5
Lighting.Brightness = 2.1
Lighting.ExposureCompensation = -0.06
Lighting.Ambient = rgb(113, 97, 128)
Lighting.OutdoorAmbient = rgb(155, 150, 172)
Lighting.ColorShift_Top = rgb(36, 23, 8)
Lighting.GlobalShadows = true
Lighting.ShadowSoftness = 0.35

local color = Instance.new("ColorCorrectionEffect")
color.Name = "PaletaCaricatura"
color.Contrast = 0.09
color.Saturation = 0.12
color.TintColor = rgb(255, 250, 242)
color.Parent = Lighting

local brillos = Instance.new("BloomEffect")
brillos.Name = "BrilloCaricatura"
brillos.Intensity = 0.12
brillos.Size = 16
brillos.Threshold = 1.6
brillos.Parent = Lighting

local paleta = {
	Piso = rgb(106, 165, 75),
	Borde = rgb(219, 158, 91),
	Cartel = rgb(91, 62, 119),
	SpawnLobby = rgb(157, 130, 193),
	Obstaculo = rgb(229, 113, 99),
	Rampa = rgb(223, 169, 94),
	Tee = rgb(146, 191, 85),
	TeePractica = rgb(146, 191, 85),
	Arena = rgb(244, 211, 151),
	Agua = rgb(40, 193, 185),
	FondoCopa = rgb(53, 43, 67),
	Asta = rgb(255, 244, 214),
	Bandera = rgb(238, 93, 91),
}
local original = {
	rgb(163, 162, 165), rgb(110, 110, 115),
	rgb(120, 200, 120), rgb(235, 220, 180),
	rgb(64, 206, 201), rgb(255, 111, 97),
	Color3.new(1, 1, 1),
}

local function esColorOriginal(actual)
	for _, esperado in ipairs(original) do
		if math.abs(actual.R - esperado.R) < 0.004
			and math.abs(actual.G - esperado.G) < 0.004
			and math.abs(actual.B - esperado.B) < 0.004 then
			return true
		end
	end
	return false
end

local function franjas(piso)
	if piso.Size.X < 8 or piso.Size.Z < 4 then return end
	-- Una franja cada dos tramos; piezas finas, sin sombras ni consultas físicas.
	for inicio = 0, piso.Size.X - 0.25, 12 do
		local ancho = math.min(6, piso.Size.X - inicio - 0.06)
		if ancho <= 0.12 then continue end
		local tramo = Instance.new("Part")
		tramo.Name = "FranjaCaricatura"
		tramo.Size = Vector3.new(ancho, 0.02, piso.Size.Z - 0.06)
		tramo.CFrame = piso.CFrame * CFrame.new(-piso.Size.X / 2 + inicio + ancho / 2 + 0.03, piso.Size.Y / 2 + 0.012, 0)
		tramo.Anchored = true
		tramo.CanCollide = false
		tramo.CanQuery = false
		tramo.CanTouch = false
		tramo.CastShadow = false
		tramo.Material = Enum.Material.SmoothPlastic
		tramo.Color = rgb(115, 174, 81)
		tramo.Parent = piso
	end
end

local carpetas = setmetatable({}, { __mode = "k" })
local function pintar(pieza, raiz)
	if not pieza:IsA("BasePart") or not pieza.Anchored then return end
	local padre = pieza.Parent
	if padre ~= raiz and not (raiz.Name == "Hoyos" and padre and padre.Parent == raiz and padre.Name:match("^Hoyo_%d+$")) then return end
	local nuevo = paleta[pieza.Name]
	if not nuevo or not esColorOriginal(pieza.Color) then return end
	pieza.Color = nuevo
	if pieza.Name == "Piso" then franjas(pieza) end
end

local function observarCampo(raiz)
	if (raiz.Name ~= "Lobby" and raiz.Name ~= "Hoyos") or carpetas[raiz] then return end
	carpetas[raiz] = true
	raiz.DescendantAdded:Connect(function(pieza) pintar(pieza, raiz) end)
	for _, pieza in ipairs(raiz:GetDescendants()) do pintar(pieza, raiz) end
end

local function delinear(objeto, transparencia)
	if objeto:FindFirstChild("ContornoCaricatura") then return end
	local borde = Instance.new("Highlight")
	borde.Name = "ContornoCaricatura"
	borde.Adornee = objeto
	borde.DepthMode = Enum.HighlightDepthMode.Occluded
	borde.FillTransparency = 1
	borde.OutlineColor = contorno
	borde.OutlineTransparency = transparencia
	borde.Parent = objeto
end

local function observarPersonaje(personaje)
	local function palo(objeto)
		if objeto:IsA("Model") and objeto.Name == "PaloGolf" then delinear(objeto, 0.3) end
	end
	personaje.ChildAdded:Connect(palo)
	for _, hijo in ipairs(personaje:GetChildren()) do palo(hijo) end
end

jugador.CharacterAdded:Connect(observarPersonaje)
if jugador.Character then observarPersonaje(jugador.Character) end

local function observarRaiz(raiz)
	observarCampo(raiz)
	if raiz.Name ~= "Bolas" or carpetas[raiz] then return end
	carpetas[raiz] = true
	local function bola(objeto)
		if objeto:IsA("BasePart") and objeto.Name == "Bola_" .. jugador.UserId then
			delinear(objeto, 0.18)
		end
	end
	raiz.ChildAdded:Connect(bola)
	for _, objeto in ipairs(raiz:GetChildren()) do bola(objeto) end
end

workspace.ChildAdded:Connect(observarRaiz)
for _, raiz in ipairs(workspace:GetChildren()) do observarRaiz(raiz) end

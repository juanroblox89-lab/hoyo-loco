-- Script visual del cliente. El servidor sigue controlando la habilidad y la bola.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
if not RunService:IsClient() then return end

local compartido = ReplicatedStorage:WaitForChild("Compartido")
local Nombres = require(compartido:WaitForChild("Nombres"))
local Config = require(compartido:WaitForChild("Config"))
local bolas = workspace:WaitForChild(Nombres.CarpetaBolas)
local remotos = ReplicatedStorage:WaitForChild(Nombres.CarpetaRemotos)
local estado = remotos:WaitForChild(Nombres.RemotoEstado)
local rayos = {}
local numeroHoyo
local cantidad = 7
local azul = Color3.fromRGB(46, 136, 255)
local hielo = Color3.fromRGB(204, 249, 255)

local function bolaDe(datos)
	local id = datos.userId
	if typeof(id) ~= "number" then
		-- El aviso actual sólo incluye DisplayName. Si es ambiguo, no adivinar el dueño.
		for _, jugador in ipairs(Players:GetPlayers()) do
			if jugador.DisplayName ~= datos.jugador then continue end
			if id then return nil end
			id = jugador.UserId
		end
	end
	if not id then return nil end
	for _, bola in ipairs(bolas:GetChildren()) do
		if bola:IsA("BasePart") and bola:GetAttribute(Nombres.AtributoDueno) == id then return bola end
	end
	return nil
end

local function copaActiva()
	local raiz = workspace:FindFirstChild(Nombres.CarpetaHoyos)
	if not raiz or not numeroHoyo then return nil end
	local hoyos = {}
	for _, h in ipairs(raiz:GetChildren()) do
		if h:IsA("Model") and h:FindFirstChild(Nombres.PiezaTee) and h:FindFirstChild(Nombres.PiezaCopa) then
			table.insert(hoyos, h)
		end
	end
	table.sort(hoyos, function(a, b) return (a:GetAttribute("Orden") or 0) < (b:GetAttribute("Orden") or 0) end)
	local h = hoyos[numeroHoyo]
	local copa = h and h:FindFirstChild(Nombres.PiezaCopa)
	return if copa and copa:IsA("BasePart") then copa else nil
end

local function limpiar(bola)
	local efecto = rayos[bola]
	if not efecto then return end
	efecto.raiz:Destroy()
	rayos[bola] = nil
end

local function iniciar(bola)
	limpiar(bola)
	local raiz = Instance.new("Folder")
	raiz.Name = "RayosIman"
	local base = Instance.new("Part")
	base.Name = "AnclaVisual"
	base.Size = Vector3.one * 0.1
	base.Transparency = 1
	base.Anchored = true
	base.CanQuery = false
	base.CanCollide = false
	base.CanTouch = false
	base.CastShadow = false
	base.Parent = raiz
	local nodos, capas = {}, {}
	for i = 0, cantidad do
		local a = Instance.new("Attachment")
		a.Parent = base
		nodos[i] = a
		if i == 0 then continue end
		for capa = 1, 2 do
			local b = Instance.new("Beam")
			b.Attachment0, b.Attachment1 = nodos[i - 1], a
			b.FaceCamera = true
			b.Segments = 1
			b.Width0, b.Width1 = if capa == 1 then 0.25 else 0.095, if capa == 1 then 0.20 else 0.074
			b.Color = if capa == 1 then ColorSequence.new(azul) else ColorSequence.new(hielo, Color3.fromRGB(90, 206, 255))
			b.Transparency = NumberSequence.new(if capa == 1 then 0.42 else 0.07)
			b.LightEmission = 1
			b.LightInfluence = 0
			b.Enabled = false
			b.Parent = base
			capas[#capas + 1] = b
		end
	end
	local chispa = Instance.new("ParticleEmitter")
	chispa.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	chispa.Color = ColorSequence.new(hielo, azul)
	chispa.LightEmission = 1
	chispa.Speed = NumberRange.new(2.5, 5)
	chispa.Lifetime = NumberRange.new(0.16, 0.29)
	chispa.Rate = 24
	chispa.SpreadAngle = Vector2.new(180, 180)
	chispa.Size = NumberSequence.new(0.32, 0)
	chispa.Transparency = NumberSequence.new(0.08, 1)
	chispa.Parent = nodos[0]
	base.Position = bola.Position
	raiz.Parent = workspace
	rayos[bola] = {
		raiz = raiz, base = base, nodos = nodos, capas = capas,
		copa = copaActiva(), fin = os.clock() + Config.ImanDuracion,
		semilla = math.random() * 100,
	}
end

estado.OnClientEvent:Connect(function(datos)
	if typeof(datos) ~= "table" then return end
	if datos.fase == "Jugando" then
		numeroHoyo = datos.hoyo
	elseif datos.fase == "Entre" or datos.fase == "Podio" or datos.fase == "Preparando" or datos.fase == "Esperando" then
		numeroHoyo = nil
		for bola in pairs(rayos) do limpiar(bola) end
	elseif datos.fase == "Objeto" and datos.objeto == "Iman" then
		local bola = bolaDe(datos)
		if bola and not bola.Anchored then iniciar(bola) end
	end
end)

RunService.RenderStepped:Connect(function()
	local ahora = os.clock()
	for bola, efecto in pairs(rayos) do
		if not bola:IsDescendantOf(bolas) or ahora >= efecto.fin or bola.Anchored then
			limpiar(bola)
			continue
		end
		local origen = bola.Position + Vector3.new(0, bola.Size.Y * 0.20, 0)
		efecto.base.Position = origen
		local v = efecto.copa and efecto.copa.Parent and (efecto.copa.Position - origen) or bola.AssemblyLinearVelocity
		local plano = Vector3.new(v.X, 0, v.Z)
		local eje = if plano.Magnitude > 0.04 then plano.Unit else Vector3.xAxis
		local largo = if efecto.copa then math.min(22, plano.Magnitude) else 3.4
		local tick = math.floor(ahora * 18)
		local habilitado = largo >= 0.25 and tick % 6 ~= 5
		for _, b in ipairs(efecto.capas) do b.Enabled = habilitado end
		local lado = Vector3.yAxis:Cross(eje)
		for i = 0, cantidad do
			local t = i / cantidad
			local arco = math.sin(t * math.pi)
			local amplitud = math.min(1.1, largo * 0.13)
			local ruido = math.noise(i * 1.3, tick * 0.49, efecto.semilla)
			local zigzag = (i % 2 == 0 and 1 or -1) * 0.63 + ruido * 1.5
			efecto.nodos[i].Position = eje * (largo * t) + lado * (zigzag * amplitud * arco)
				+ Vector3.yAxis * (arco * (0.35 + math.abs(ruido) * amplitud))
		end
	end
end)

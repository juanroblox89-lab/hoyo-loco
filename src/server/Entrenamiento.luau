-- Sala de entrenamiento en el lobby: muñecos con física para practicar empujar (E),
-- tirarse (R) y pegarles con la bola, más un hoyo de práctica con bola propia mientras
-- se espera la ronda. Todo en gris hasta que llegue el arte.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Nombres = require(Compartido:WaitForChild("Nombres"))
local Bolas = require(script.Parent:WaitForChild("Bolas"))
local Ragdoll = require(script.Parent:WaitForChild("Ragdoll"))
local Carrito = require(script.Parent:WaitForChild("Carrito"))

local Entrenamiento = {}

local ORIGEN = Vector3.new(-70, 0, -40) -- esquina de la sala, lejos de los hoyos
local ANCHO, LARGO = 44, 36
local GRIS = Color3.fromRGB(163, 162, 165)
local GRIS_OSCURO = Color3.fromRGB(110, 110, 115)
local ETIQUETA_MUNECO = "Muneco"

local carpeta: Folder
local spawn: SpawnLocation
local teePractica: BasePart
local copaPractica: BasePart
local practicaActiva = false
local hogares: { [Model]: CFrame } = {}

local function pieza(nombre: string, tam: Vector3, pos: Vector3, color: Color3?)
	local p = Instance.new("Part")
	p.Name = nombre
	p.Anchored = true
	p.Size = tam
	p.Position = ORIGEN + pos
	p.Color = color or GRIS
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = carpeta
	return p
end

local function cartel(texto: string)
	local c = pieza("Cartel", Vector3.new(20, 5, 0.5), Vector3.new(ANCHO / 2, 6, LARGO + 0.25), GRIS_OSCURO)
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Front
	g.CanvasSize = Vector2.new(800, 200)
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.GothamBold
	t.TextScaled = true
	t.TextColor3 = Color3.new(1, 1, 1)
	t.Text = texto
	t.Parent = g
	g.Parent = c
end

local function crearMuneco(i: number, pos: Vector3)
	local desc = Instance.new("HumanoidDescription")
	local gris = Color3.fromRGB(190, 190, 195)
	desc.HeadColor, desc.TorsoColor = gris, gris
	desc.LeftArmColor, desc.RightArmColor = gris, gris
	desc.LeftLegColor, desc.RightLegColor = gris, gris
	local m = Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
	m.Name = "Muneco_" .. i
	local hum = m:FindFirstChildOfClass("Humanoid") :: Humanoid
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.MaxHealth = math.huge
	hum.Health = math.huge
	hum.WalkSpeed = 0
	hum.JumpPower = 0
	local casa = CFrame.new(ORIGEN + pos + Vector3.new(0, 3.2, 0)) * CFrame.Angles(0, math.rad(180), 0)
	m:PivotTo(casa)
	m.Parent = carpeta
	local raiz = m:FindFirstChild("HumanoidRootPart") :: BasePart
	raiz:SetNetworkOwner(nil)
	CollectionService:AddTag(m, ETIQUETA_MUNECO)
	Ragdoll.prepararMuneco(m)
	hogares[m] = casa
end

function Entrenamiento.munecos(): { Model }
	return CollectionService:GetTagged(ETIQUETA_MUNECO)
end

function Entrenamiento.crear()
	if workspace:FindFirstChild("Lobby") then return end
	carpeta = Instance.new("Folder")
	carpeta.Name = "Lobby"
	carpeta.Parent = workspace

	pieza("Borde", Vector3.new(ANCHO, 2, 1), Vector3.new(ANCHO / 2, 1.5, -0.5), GRIS_OSCURO)
	pieza("Borde", Vector3.new(ANCHO, 2, 1), Vector3.new(ANCHO / 2, 1.5, LARGO + 0.5), GRIS_OSCURO)
	pieza("Borde", Vector3.new(1, 2, LARGO), Vector3.new(-0.5, 1.5, LARGO / 2), GRIS_OSCURO)
	pieza("Borde", Vector3.new(1, 2, LARGO), Vector3.new(ANCHO + 0.5, 1.5, LARGO / 2), GRIS_OSCURO)
	cartel("ENTRENAMIENTO\nE empuja · R te tiras · súbete al carrito")

	spawn = Instance.new("SpawnLocation")
	spawn.Name = "SpawnLobby"
	spawn.Anchored = true
	spawn.Size = Vector3.new(8, 1, 8)
	spawn.Position = ORIGEN + Vector3.new(8, 0.05, 8)
	spawn.Color = GRIS_OSCURO
	spawn.Material = Enum.Material.SmoothPlastic
	spawn.Duration = 0
	spawn.Parent = carpeta
	for _, s in workspace:GetDescendants() do
		if s:IsA("SpawnLocation") and s ~= spawn then s.Enabled = false end
	end

	-- Muñecos en fila, mirando a la entrada
	for i = 1, 3 do crearMuneco(i, Vector3.new(26 + (i - 1) * 6, 0.5, 8)) end

	-- Carrito de golf, con el frente hacia los muñecos (+X)
	Carrito.crear(carpeta, CFrame.lookAt(ORIGEN + Vector3.new(14, 0.5, 16), ORIGEN + Vector3.new(30, 0.5, 16)))

	-- Hoyo de práctica a lo largo de la sala (el agujero con su copa invisible)
	teePractica = pieza("TeePractica", Vector3.new(4, 0.2, 6), Vector3.new(8, 0.6, 26), Color3.fromRGB(120, 200, 120))
	teePractica.CanCollide = false
	local cx = 36 -- centro del agujero
	pieza("FondoCopa", Vector3.new(2, 0.4, 2), Vector3.new(cx, -0.9, 26), GRIS_OSCURO)
	-- Piso en 4 partes alrededor del agujero
	pieza("Piso", Vector3.new(cx - 1, 1, LARGO), Vector3.new((cx - 1) / 2, 0, LARGO / 2))
	pieza("Piso", Vector3.new(ANCHO - cx - 1, 1, LARGO), Vector3.new(cx + 1 + (ANCHO - cx - 1) / 2, 0, LARGO / 2))
	pieza("Piso", Vector3.new(2, 1, 25), Vector3.new(cx, 0, 12.5))
	pieza("Piso", Vector3.new(2, 1, LARGO - 27), Vector3.new(cx, 0, 27 + (LARGO - 27) / 2))
	copaPractica = pieza(Nombres.PiezaCopa, Vector3.new(1.8, 1, 1.8), Vector3.new(cx, -0.2, 26))
	copaPractica.Name = "CopaPractica"
	copaPractica.Transparency = 1
	copaPractica.CanCollide = false
	local asta = pieza("Asta", Vector3.new(0.2, 7, 0.2), Vector3.new(cx, 3, 26.8), Color3.new(1, 1, 1))
	asta.CanCollide = false
	local bandera = pieza("Bandera", Vector3.new(0.1, 1.4, 2), Vector3.new(cx, 5.6, 27.8), Color3.fromRGB(255, 111, 97))
	bandera.CanCollide = false

	-- Si un muñeco sale volando o se cae del mapa, vuelve a su lugar cuando se levanta.
	task.spawn(function()
		while carpeta.Parent do
			task.wait(2)
			for m, casa in hogares do
				local raiz = m:FindFirstChild("HumanoidRootPart") :: BasePart?
				if raiz and not Ragdoll.estaTumbado(m) and ((raiz.Position - casa.Position).Magnitude > 3 or raiz.Position.Y < -20) then
					m:PivotTo(casa)
					raiz.AssemblyLinearVelocity = Vector3.zero
				end
			end
		end
	end)
end

local function bolaDePractica(j: Player)
	if not practicaActiva or not j.Parent then return end
	local lado = (j.UserId % 5 - 2) * 1.1
	Bolas.crear(j, teePractica.Position + Vector3.new(0, 0.1, lado), copaPractica)
end

function Entrenamiento.activarPractica()
	if practicaActiva then return end
	practicaActiva = true
	Bolas.alTerminar(function(j)
		task.delay(1.5, bolaDePractica, j) -- metió en el hoyo de práctica: otra bola
	end)
	for _, j in Players:GetPlayers() do bolaDePractica(j) end
end

function Entrenamiento.desactivarPractica()
	Carrito.bajarTodos() -- nadie va al hoyo arrastrando el carrito
	if not practicaActiva then return end
	practicaActiva = false
	Bolas.alTerminar(function() end)
	Bolas.quitarTodas()
end

function Entrenamiento.alEntrar(j: Player)
	if practicaActiva then
		j.CharacterAdded:Wait()
		task.wait(0.5)
		bolaDePractica(j)
	end
end

function Entrenamiento.llevarAlLobby(j: Player)
	local raiz = j.Character and j.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if raiz and spawn then
		raiz.CFrame = spawn.CFrame * CFrame.new(math.random(-3, 3), 3, math.random(-3, 3))
	end
end

return Entrenamiento

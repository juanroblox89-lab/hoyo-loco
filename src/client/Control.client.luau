-- Tiro: mantener (clic, toque o botón) para cargar la potencia, soltar para tirar.
-- Se apunta con la cámara. La interfaz es provisional (gris) hasta que llegue el arte.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Nombres = require(Compartido:WaitForChild("Nombres"))
local remotos = ReplicatedStorage:WaitForChild(Nombres.CarpetaRemotos)
local remTirar = remotos:WaitForChild(Nombres.RemotoTirar) :: RemoteEvent
local remEstado = remotos:WaitForChild(Nombres.RemotoEstado) :: RemoteEvent
local remEmpujar = remotos:WaitForChild(Nombres.RemotoEmpujar) :: RemoteEvent
local remTirarse = remotos:WaitForChild(Nombres.RemotoTirarse) :: RemoteEvent
local remUsar = remotos:WaitForChild(Nombres.RemotoUsarObjeto) :: RemoteEvent

local jugador = Players.LocalPlayer
local camara = workspace.CurrentCamera
local carpetaBolas = workspace:WaitForChild(Nombres.CarpetaBolas)

-- Interfaz
local gui = Instance.new("ScreenGui")
gui.Name = "HoyoLocoUI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = jugador:WaitForChild("PlayerGui")

local estadoTxt = Instance.new("TextLabel")
estadoTxt.Size = UDim2.new(0, 420, 0, 36)
estadoTxt.Position = UDim2.new(0.5, -210, 0, 48)
estadoTxt.BackgroundColor3 = Color3.fromRGB(25, 25, 28)
estadoTxt.BackgroundTransparency = 0.2
estadoTxt.TextColor3 = Color3.new(1, 1, 1)
estadoTxt.Font = Enum.Font.GothamBold
estadoTxt.TextSize = 18
estadoTxt.Text = ""
estadoTxt.Parent = gui
Instance.new("UICorner", estadoTxt).CornerRadius = UDim.new(0, 10)

local avisoTxt = estadoTxt:Clone()
avisoTxt.Position = UDim2.new(0.5, -210, 0, 92)
avisoTxt.TextSize = 16
avisoTxt.Visible = false
avisoTxt.Parent = gui

local barraFondo = Instance.new("Frame")
barraFondo.Size = UDim2.new(0, 260, 0, 14)
barraFondo.Position = UDim2.new(0.5, -130, 1, -90)
barraFondo.BackgroundColor3 = Color3.fromRGB(25, 25, 28)
barraFondo.Visible = false
barraFondo.Parent = gui
Instance.new("UICorner", barraFondo).CornerRadius = UDim.new(1, 0)
local barra = Instance.new("Frame")
barra.Size = UDim2.new(0, 0, 1, 0)
barra.BackgroundColor3 = Color3.fromRGB(255, 209, 72)
barra.Parent = barraFondo
Instance.new("UICorner", barra).CornerRadius = UDim.new(1, 0)

local boton = Instance.new("TextButton") -- para celular
boton.Size = UDim2.new(0, 96, 0, 96)
boton.Position = UDim2.new(1, -130, 1, -230)
boton.BackgroundColor3 = Color3.fromRGB(25, 25, 28)
boton.BackgroundTransparency = 0.2
boton.TextColor3 = Color3.new(1, 1, 1)
boton.Font = Enum.Font.GothamBold
boton.TextSize = 18
boton.Text = "TIRAR"
boton.Visible = UserInputService.TouchEnabled
boton.Parent = gui
Instance.new("UICorner", boton).CornerRadius = UDim.new(1, 0)

-- Botones de empujar y tirarse (celular). En PC: E empuja, R te tiras.
local function botonChico(texto: string, y: number): TextButton
	local b = boton:Clone()
	b.Size = UDim2.new(0, 72, 0, 72)
	b.Position = UDim2.new(1, -230, 1, y)
	b.TextSize = 13
	b.Text = texto
	b.Parent = gui
	return b
end
local botonEmpujar = botonChico("EMPUJAR", -230)
local botonTirarse = botonChico("TIRARSE", -140)
botonEmpujar.Activated:Connect(function() remEmpujar:FireServer() end)
botonTirarse.Activated:Connect(function() remTirarse:FireServer("manual") end)

-- Objeto en mano (Q o botón USAR)
local NOMBRE_OBJETO = { Iman = "Imán", Humo = "Humo", Rafaga = "Ráfaga", Congelar = "Congelar" }
local objetoTxt = Instance.new("TextButton")
objetoTxt.Size = UDim2.new(0, 170, 0, 40)
objetoTxt.Position = UDim2.new(0, 16, 1, -120)
objetoTxt.BackgroundColor3 = Color3.fromRGB(25, 25, 28)
objetoTxt.BackgroundTransparency = 0.2
objetoTxt.TextColor3 = Color3.fromRGB(255, 209, 72)
objetoTxt.Font = Enum.Font.GothamBold
objetoTxt.TextSize = 16
objetoTxt.Visible = false
objetoTxt.Parent = gui
Instance.new("UICorner", objetoTxt).CornerRadius = UDim.new(0, 10)
objetoTxt.Activated:Connect(function() remUsar:FireServer() end)
local function mostrarObjeto()
	local o = jugador:GetAttribute(Nombres.AtributoObjeto)
	objetoTxt.Visible = o ~= nil
	local tecla = if UserInputService.TouchEnabled then "tocar" else "Q"
	objetoTxt.Text = if o then (NOMBRE_OBJETO[o] or o) .. "  ·  " .. tecla else ""
end
jugador:GetAttributeChangedSignal(Nombres.AtributoObjeto):Connect(mostrarObjeto)
mostrarObjeto()

-- Flecha de dirección
local flecha = Instance.new("Part")
flecha.Name = "FlechaTiro"
flecha.Anchored = true
flecha.CanCollide = false
flecha.CanQuery = false
flecha.CanTouch = false
flecha.Material = Enum.Material.Neon
flecha.Color = Color3.fromRGB(255, 209, 72)
flecha.Transparency = 1
flecha.Size = Vector3.new(0.15, 0.15, 1)

local function miBola(): BasePart?
	for _, b in carpetaBolas:GetChildren() do
		if b:GetAttribute(Nombres.AtributoDueno) == jugador.UserId then return b :: BasePart end
	end
	return nil
end

local function puedeTirar(bola: BasePart?): boolean
	if not bola or bola.Anchored then return false end
	local raiz = jugador.Character and jugador.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not raiz then return false end
	return (raiz.Position - bola.Position).Magnitude <= Config.DistanciaParaTirar
		and bola.AssemblyLinearVelocity.Magnitude < Config.VelocidadDeReposo * 2
end

local function direccionCamara(): Vector3
	local v = camara.CFrame.LookVector
	local plano = Vector3.new(v.X, 0, v.Z)
	return if plano.Magnitude > 0.01 then plano.Unit else Vector3.new(1, 0, 0)
end

local cargando = false
local inicioCarga = 0
local function potenciaActual(): number
	local t = ((os.clock() - inicioCarga) / Config.CicloPotencia) % 2
	return if t <= 1 then t else 2 - t
end

local function empezar()
	if cargando then return end
	if not puedeTirar(miBola()) then return end
	cargando = true
	inicioCarga = os.clock()
	barraFondo.Visible = true
end

local function soltar()
	if not cargando then return end
	cargando = false
	barraFondo.Visible = false
	remTirar:FireServer(direccionCamara(), potenciaActual())
end

UserInputService.InputBegan:Connect(function(input, procesado)
	if procesado then return end
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.ButtonR2 then
		empezar()
	elseif input.KeyCode == Enum.KeyCode.E or input.KeyCode == Enum.KeyCode.ButtonX then
		remEmpujar:FireServer()
	elseif input.KeyCode == Enum.KeyCode.R or input.KeyCode == Enum.KeyCode.ButtonY then
		remTirarse:FireServer("manual")
	elseif input.KeyCode == Enum.KeyCode.Q or input.KeyCode == Enum.KeyCode.ButtonB then
		remUsar:FireServer()
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.ButtonR2 then
		soltar()
	end
end)
boton.MouseButton1Down:Connect(empezar)
boton.MouseButton1Up:Connect(soltar)

-- Trayectoria punteada mientras cargas: misma fórmula que el servidor (Bolas.tirar),
-- sin freno ni rebotes, solo el primer vuelo. Se corta al tocar algo.
local PUNTOS = 14
local puntos = {}
for i = 1, PUNTOS do
	local p = Instance.new("Part")
	p.Name = "PuntoTrayectoria"
	p.Shape = Enum.PartType.Ball
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.Color = Color3.fromRGB(255, 255, 255)
	p.Size = Vector3.one * 0.28
	p.Transparency = 1
	p.Parent = workspace
	puntos[i] = p
end
local rayTray = RaycastParams.new()
rayTray.FilterType = Enum.RaycastFilterType.Exclude

local function ocultarTrayectoria()
	for _, p in puntos do p.Transparency = 1 end
end

local function dibujarTrayectoria(bola: BasePart, potencia: number)
	local ang = math.rad(Config.AnguloElevacion)
	local d = direccionCamara()
	local dir = (d * math.cos(ang) + Vector3.yAxis * math.sin(ang)).Unit
	local vel = dir * (Config.VelocidadMinima + (Config.VelocidadMaxima - Config.VelocidadMinima) * potencia)
	local g = Vector3.new(0, -workspace.Gravity, 0)
	rayTray.FilterDescendantsInstances = { carpetaBolas, jugador.Character, flecha, table.unpack(puntos) }
	local anterior = bola.Position
	local cortado = false
	for i = 1, PUNTOS do
		local t = i * 0.06
		local pos = bola.Position + vel * t + 0.5 * g * t * t
		if not cortado then
			local hit = workspace:Raycast(anterior, pos - anterior, rayTray)
			if hit then
				pos = hit.Position
				cortado = true
			end
		elseif cortado then
			puntos[i].Transparency = 1
			continue
		end
		puntos[i].Position = pos
		puntos[i].Transparency = 0.15 + (i / PUNTOS) * 0.6
		anterior = pos
	end
end

-- Correr con Shift (o L3 en mando)
local corriendo = false
local function ponerVelocidad()
	local hum = jugador.Character and jugador.Character:FindFirstChildOfClass("Humanoid")
	if hum then hum.WalkSpeed = if corriendo then Config.VelocidadCorrer else Config.VelocidadCaminar end
end
-- Sin filtrar procesado: Roblox marca Shift como usado por el bloqueo de cámara.
UserInputService.InputBegan:Connect(function(input)
	if UserInputService:GetFocusedTextBox() then return end
	if input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.ButtonL3 then
		corriendo = true
		ponerVelocidad()
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.ButtonL3 then
		corriendo = false
		ponerVelocidad()
	end
end)
jugador.CharacterAdded:Connect(function() task.wait(0.2) ponerVelocidad() end)

RunService.RenderStepped:Connect(function()
	local bola = miBola()
	local listo = puedeTirar(bola)
	if bola and listo and cargando then
		dibujarTrayectoria(bola, potenciaActual())
	else
		ocultarTrayectoria()
	end
	if bola and listo then
		local largo = 3 + (if cargando then potenciaActual() * 9 else 0)
		local d = direccionCamara()
		flecha.Size = Vector3.new(0.15, 0.15, largo)
		flecha.CFrame = CFrame.lookAt(bola.Position, bola.Position + d) * CFrame.new(0, 0, -largo / 2)
		flecha.Transparency = 0.2
		flecha.Parent = workspace
	else
		flecha.Transparency = 1
	end
	if cargando then
		barra.Size = UDim2.new(potenciaActual(), 0, 1, 0)
	end
	boton.AutoButtonColor = listo
end)

-- Estado de la partida
local estado: any = {}
local function aviso(texto: string)
	avisoTxt.Text = texto
	avisoTxt.Visible = true
	task.delay(3, function()
		if avisoTxt.Text == texto then avisoTxt.Visible = false end
	end)
end

remEstado.OnClientEvent:Connect(function(e)
	if type(e) ~= "table" then return end
	if e.fase == "Objeto" then
		aviso(e.jugador .. " usó " .. (NOMBRE_OBJETO[e.objeto] or e.objeto))
		return
	end
	if e.fase == "Llegada" then
		aviso(string.format("%s llegó %dº en %d tiros (+%d)", e.jugador, e.puesto, e.tiros, e.puntos))
	else
		estado = e
		if e.fase == "Podio" and e.tabla and e.tabla[1] then
			aviso("Gana " .. e.tabla[1].nombre .. " con " .. e.tabla[1].puntos .. " puntos")
		end
	end
end)

RunService.Heartbeat:Connect(function()
	local quedan = if estado.fin then math.max(0, math.ceil(estado.fin - workspace:GetServerTimeNow())) else nil
	if estado.fase == "Esperando" then
		estadoTxt.Text = "Esperando jugadores…"
	elseif estado.fase == "Preparando" then
		estadoTxt.Text = "La ronda empieza en " .. tostring(quedan)
	elseif estado.fase == "Jugando" then
		estadoTxt.Text = string.format("Hoyo %d de %d · %ds", estado.hoyo, estado.total, quedan or 0)
	elseif estado.fase == "Entre" then
		estadoTxt.Text = "Siguiente hoyo en " .. tostring(quedan)
	elseif estado.fase == "Podio" then
		estadoTxt.Text = "Fin de la ronda"
	else
		estadoTxt.Text = ""
	end
end)

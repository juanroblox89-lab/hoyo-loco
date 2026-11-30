-- Bolas: creación, física (freno, reposo, agua, caída) y tiro validado por el servidor.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Nombres = require(Compartido:WaitForChild("Nombres"))
local Ragdoll = require(script.Parent:WaitForChild("Ragdoll"))

local Bolas = {}

type Estado = {
	bola: BasePart,
	jugador: Player,
	ultimoSeguro: Vector3,
	ultimoTiro: number,
	tiros: number,
	termino: boolean,
	copa: BasePart,
	imanHasta: number,
	congeladaHasta: number,
}

local estados: { [Player]: Estado } = {}
local colorPorJugador: { [Player]: Color3 } = {}
local siguienteColor = 1
local alTerminar: ((Player, number) -> ())? = nil

local carpeta = workspace:FindFirstChild(Nombres.CarpetaBolas) or Instance.new("Folder")
carpeta.Name = Nombres.CarpetaBolas
carpeta.Parent = workspace

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude

local function colorDe(jugador: Player): Color3
	if not colorPorJugador[jugador] then
		colorPorJugador[jugador] = Config.ColoresBola[(siguienteColor - 1) % #Config.ColoresBola + 1]
		siguienteColor += 1
	end
	return colorPorJugador[jugador]
end

local function devolver(e: Estado)
	e.bola.AssemblyLinearVelocity = Vector3.zero
	e.bola.AssemblyAngularVelocity = Vector3.zero
	e.bola.CFrame = CFrame.new(e.ultimoSeguro + Vector3.new(0, 0.6, 0))
end

function Bolas.alTerminar(fn: (Player, number) -> ())
	alTerminar = fn
end

function Bolas.quitarTodas()
	for _, e in estados do
		e.bola:Destroy()
	end
	table.clear(estados)
end

function Bolas.crear(jugador: Player, posicion: Vector3, copa: BasePart)
	local anterior = estados[jugador]
	if anterior then anterior.bola:Destroy() end

	local bola = Instance.new("Part")
	bola.Name = "Bola_" .. jugador.UserId
	bola.Shape = Enum.PartType.Ball
	bola.Size = Vector3.one * Config.DiametroBola
	bola.Material = Enum.Material.SmoothPlastic
	bola.Color = colorDe(jugador)
	bola.CustomPhysicalProperties = PhysicalProperties.new(1.2, 0.3, 0.35, 1, 1)
	bola.CFrame = CFrame.new(posicion + Vector3.new(0, Config.DiametroBola / 2 + 0.1, 0))
	bola:SetAttribute(Nombres.AtributoDueno, jugador.UserId)
	bola.Parent = carpeta
	bola:SetNetworkOwner(nil) -- la física la manda el servidor

	local e: Estado = { bola = bola, jugador = jugador, ultimoSeguro = posicion, ultimoTiro = 0, tiros = 0, termino = false, copa = copa, imanHasta = 0, congeladaHasta = 0 }
	estados[jugador] = e

	bola.Touched:Connect(function(otra)
		if e.termino then return end
		-- Bola rápida que golpea a alguien: lo tumba (gracioso, también a su dueño)
		local char = otra.Parent
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hum then
			local v = bola.AssemblyLinearVelocity
			if v.Magnitude >= Config.RagdollBolaVelocidad and not Ragdoll.estaTumbado(char) then
				local plano = Vector3.new(v.X, 0, v.Z)
				local dir = if plano.Magnitude > 0.1 then plano.Unit else Vector3.xAxis
				Ragdoll.tumbar(char, Config.RagdollBolaDuracion, dir * Config.RagdollBolaFuerza + Vector3.new(0, 22, 0))
			end
			return
		end
		if otra == copa then
			e.termino = true
			bola.Anchored = true
			bola.Transparency = 0.6
			if alTerminar then alTerminar(jugador, e.tiros) end
		elseif otra:GetAttribute(Nombres.AtributoAgua) then
			task.defer(devolver, e)
		end
	end)
end

function Bolas.estaQuieta(e: Estado): boolean
	return e.bola.AssemblyLinearVelocity.Magnitude < Config.VelocidadDeReposo
end

function Bolas.tirar(jugador: Player, direccion: Vector3, potencia: number)
	local e = estados[jugador]
	if not e or e.termino then return end
	if typeof(direccion) ~= "Vector3" or typeof(potencia) ~= "number" then return end
	if potencia ~= potencia then return end -- NaN
	potencia = math.clamp(potencia, 0, 1)

	local ahora = os.clock()
	if ahora - e.ultimoTiro < Config.EsperaEntreTiros then return end
	if not Bolas.estaQuieta(e) then return end
	if os.clock() < e.congeladaHasta then return end

	local raiz = jugador.Character and jugador.Character:FindFirstChild("HumanoidRootPart")
	if not raiz or (raiz.Position - e.bola.Position).Magnitude > Config.DistanciaParaTirar then return end
	if Ragdoll.estaTumbado(jugador.Character) then return end -- tumbado no se tira

	local plano = Vector3.new(direccion.X, 0, direccion.Z)
	if plano.Magnitude < 0.01 then return end
	plano = plano.Unit
	local ang = math.rad(Config.AnguloElevacion)
	local dir = (plano * math.cos(ang) + Vector3.yAxis * math.sin(ang)).Unit
	local velocidad = Config.VelocidadMinima + (Config.VelocidadMaxima - Config.VelocidadMinima) * potencia

	e.ultimoTiro = ahora
	e.tiros += 1
	e.bola.AssemblyLinearVelocity = dir * velocidad
end

-- Objetos -------------------------------------------------------------------
function Bolas.bolaDe(jugador: Player): BasePart?
	local e = estados[jugador]
	return if e and not e.termino then e.bola else nil
end

function Bolas.iman(jugador: Player, segundos: number)
	local e = estados[jugador]
	if not e or e.termino then return end
	e.imanHasta = os.clock() + segundos
	-- Arranque: si estaba quieta, el freno de reposo se comería el empujón suave
	local d = e.copa.Position - e.bola.Position
	local plano = Vector3.new(d.X, 0, d.Z)
	if plano.Magnitude > 0.5 then
		e.bola.AssemblyLinearVelocity += Vector3.new(0, 3, 0) -- la despega del piso para que arranque
	end
end

-- Empuja las bolas de otros que estén cerca de centro.
function Bolas.rafaga(jugador: Player, centro: Vector3, radio: number, fuerza: number)
	for j, e in estados do
		if j ~= jugador and not e.termino and os.clock() >= e.congeladaHasta then
			local d = e.bola.Position - centro
			local plano = Vector3.new(d.X, 0, d.Z)
			if plano.Magnitude <= radio and plano.Magnitude > 0.1 then
				e.bola.AssemblyLinearVelocity += plano.Unit * fuerza + Vector3.new(0, 12, 0)
			end
		end
	end
end

-- Congela la bola rival más cercana a centro. Devuelve el jugador afectado.
function Bolas.congelarCercana(jugador: Player, centro: Vector3, segundos: number): Player?
	local mejor, dist = nil, math.huge
	for j, e in estados do
		if j ~= jugador and not e.termino then
			local d = (e.bola.Position - centro).Magnitude
			if d < dist then mejor, dist = j, d end
		end
	end
	if not mejor then return nil end
	local e = estados[mejor]
	e.congeladaHasta = os.clock() + segundos
	e.bola.Anchored = true
	local hielo = Instance.new("Part")
	hielo.Name = "Hielo"
	hielo.Anchored = true
	hielo.CanCollide = false
	hielo.CanQuery = false
	hielo.CanTouch = false
	hielo.Size = Vector3.one * (Config.DiametroBola * 2.2)
	hielo.CFrame = e.bola.CFrame
	hielo.Material = Enum.Material.Ice
	hielo.Color = Color3.fromRGB(170, 220, 255)
	hielo.Transparency = 0.35
	hielo.Parent = e.bola
	task.delay(segundos, function()
		if hielo.Parent then hielo:Destroy() end
		if e.bola.Parent and not e.termino then e.bola.Anchored = false end
	end)
	return mejor
end

-- Freno por superficie y control de reposo/caída.
RunService.Heartbeat:Connect(function(dt)
	for _, e in estados do
		local bola = e.bola
		if e.termino or not bola.Parent or bola.Anchored then continue end

		-- Imán: atrae la bola hacia la copa
		if os.clock() < e.imanHasta and e.copa.Parent then
			local d = e.copa.Position - bola.Position
			local plano = Vector3.new(d.X, 0, d.Z)
			-- Guía la bola hacia la copa y frena al acercarse (no la lanza de largo)
			local v = bola.AssemblyLinearVelocity
			local deseada = if plano.Magnitude > 0.3 then plano.Unit * math.min(Config.ImanVelocidad, plano.Magnitude * 2.5) else Vector3.zero
			local actual = Vector3.new(v.X, 0, v.Z)
			local nueva = actual:Lerp(deseada, math.min(1, 5 * dt))
			bola.AssemblyLinearVelocity = Vector3.new(nueva.X, v.Y, nueva.Z)
		end

		if bola.Position.Y < Config.AlturaLimite then
			devolver(e)
			continue
		end

		rayParams.FilterDescendantsInstances = { carpeta }
		local hit = workspace:Raycast(bola.Position, Vector3.new(0, -(Config.DiametroBola / 2 + 0.3), 0), rayParams)
		if hit and not hit.Instance:GetAttribute(Nombres.AtributoAgua) then
			local freno = if hit.Material == Enum.Material.Sand then Config.FrenoArena else Config.FrenoCesped
			local v = bola.AssemblyLinearVelocity
			local plano = Vector3.new(v.X, 0, v.Z)
			local nuevo = plano * math.max(0, 1 - freno * dt)
			if nuevo.Magnitude < Config.VelocidadDeReposo and math.abs(v.Y) < 1 and os.clock() >= e.imanHasta then
				bola.AssemblyLinearVelocity = Vector3.zero
				bola.AssemblyAngularVelocity = Vector3.zero
				e.ultimoSeguro = bola.Position - Vector3.new(0, Config.DiametroBola / 2, 0)
			else
				bola.AssemblyLinearVelocity = Vector3.new(nuevo.X, v.Y, nuevo.Z)
			end
		end
	end
end)

Players.PlayerRemoving:Connect(function(jugador)
	local e = estados[jugador]
	if e then e.bola:Destroy() end
	estados[jugador] = nil
	colorPorJugador[jugador] = nil
end)

return Bolas

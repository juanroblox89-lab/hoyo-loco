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

	local e: Estado = { bola = bola, jugador = jugador, ultimoSeguro = posicion, ultimoTiro = 0, tiros = 0, termino = false }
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
				Ragdoll.tumbar(char, Config.RagdollBolaDuracion, dir * Config.RagdollBolaFuerza + Vector3.new(0, 38, 0))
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

-- Freno por superficie y control de reposo/caída.
RunService.Heartbeat:Connect(function(dt)
	for _, e in estados do
		local bola = e.bola
		if e.termino or not bola.Parent then continue end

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
			if nuevo.Magnitude < Config.VelocidadDeReposo and math.abs(v.Y) < 1 then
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

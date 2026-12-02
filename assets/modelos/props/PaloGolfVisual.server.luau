-- Rojo genera un Script; la metadata RunContext = Client hace que sólo se ejecute en clientes.
-- Montaje visual: no procesa controles, no manda remotos y no modifica pelotas.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
if not RunService:IsClient() then return end

local props = script.Parent
local SwingGolf = require(props:WaitForChild("SwingGolf"))
local plantilla = props:WaitForChild("PaloGolf")
local ImpactoGolf = require(props.Parent:WaitForChild("efectos"):WaitForChild("ImpactoGolf"))
local compartido = ReplicatedStorage:WaitForChild("Compartido")
local Nombres = require(compartido:WaitForChild("Nombres"))
local Config = require(compartido:WaitForChild("Config"))
local montajes = {}
local conexiones = {}

local function desmontar(jugador, personaje)
	local info = montajes[jugador.UserId]
	if not info or (personaje and info.personaje ~= personaje) then return end
	montajes[jugador.UserId] = nil
	if info.cargaVisual then info.cargaVisual:Disconnect() end
	if info.control then info.control:Destruir() end
end

local function montar(jugador, personaje)
	desmontar(jugador)
	local info = { personaje = personaje, ultimoSwing = -math.huge }
	montajes[jugador.UserId] = info
	task.spawn(function()
		local hum = personaje:WaitForChild("Humanoid", 10)
		if not hum then return end
		local r15 = hum.RigType == Enum.HumanoidRigType.R15
		local mano = personaje:WaitForChild(if r15 then "RightHand" else "Right Arm", 10)
		if not mano or not personaje:WaitForChild("HumanoidRootPart", 10) then return end
		if montajes[jugador.UserId] ~= info or not personaje.Parent then return end
		info.control = SwingGolf.Preparar(personaje, plantilla)
		if info.control and jugador == Players.LocalPlayer then
			local function actualizarCarga()
				local potencia = personaje:GetAttribute("CargaGolfVisual")
				info.control:Cargar(if typeof(potencia) == "number" then potencia else nil)
			end
			info.cargaVisual = personaje:GetAttributeChangedSignal("CargaGolfVisual"):Connect(actualizarCarga)
			actualizarCarga()
		end
	end)
end

local function observar(jugador)
	if conexiones[jugador] then return end
	conexiones[jugador] = {
		jugador.CharacterAdded:Connect(function(personaje) montar(jugador, personaje) end),
		jugador.CharacterRemoving:Connect(function(personaje) desmontar(jugador, personaje) end),
	}
	if jugador.Character then montar(jugador, jugador.Character) end
end

Players.PlayerAdded:Connect(observar)
Players.PlayerRemoving:Connect(function(jugador)
	desmontar(jugador)
	for _, conexion in ipairs(conexiones[jugador] or {}) do conexion:Disconnect() end
	conexiones[jugador] = nil
end)
for _, jugador in ipairs(Players:GetPlayers()) do observar(jugador) end

local bolas = workspace:WaitForChild(Nombres.CarpetaBolas)
local avisoImpacto
local function conectarAviso(objeto)
	if avisoImpacto or objeto.Name ~= "GolfImpactoVisual" or not objeto:IsA("RemoteEvent") then return end
	avisoImpacto = objeto.OnClientEvent:Connect(function(id, centro, direccion, radio)
		if typeof(id) ~= "number" or typeof(centro) ~= "Vector3" or typeof(direccion) ~= "Vector3"
			or typeof(radio) ~= "number" or direccion.Magnitude < 0.01 then return end
		direccion = direccion.Unit
		ImpactoGolf.Mostrar(centro - direccion * radio, direccion)
		local info = montajes[id]
		if info and info.control then
			info.control:Reproducir({ Centro = centro, Direccion = direccion, Radio = radio, YaSalio = true })
		end
	end)
end
ReplicatedStorage.ChildAdded:Connect(conectarAviso)
local avisoExistente = ReplicatedStorage:FindFirstChild("GolfImpactoVisual")
if avisoExistente then conectarAviso(avisoExistente) end

-- Si el lugar no emite la confirmación, conserva la detección visual anterior.
local muestras = setmetatable({}, { __mode = "k" })
RunService.Heartbeat:Connect(function()
	if avisoImpacto then return end
	local ahora = os.clock()
	for _, bola in ipairs(bolas:GetChildren()) do
		if not bola:IsA("BasePart") then continue end
		local velocidad = bola.AssemblyLinearVelocity
		local anterior = muestras[bola]
		if bola.Anchored or velocidad.Magnitude > Config.VelocidadDeReposo * 2 then
			muestras[bola] = nil
		else
			muestras[bola] = bola.Position
		end
		if not anterior or bola.Anchored then continue end
		local plano = Vector3.new(velocidad.X, 0, velocidad.Z)
		if plano.Magnitude < Config.VelocidadMinima * 0.74 or velocidad.Y < -0.5 then continue end
		local info = montajes[bola:GetAttribute(Nombres.AtributoDueno)]
		if not info or not info.control or ahora - info.ultimoSwing < Config.EsperaEntreTiros then continue end
		local raiz = info.personaje:FindFirstChild("HumanoidRootPart")
		if not raiz or (raiz.Position - bola.Position).Magnitude > Config.DistanciaParaTirar + 3 then continue end
		if info.personaje:GetAttribute(Nombres.AtributoRagdoll) then continue end
		local direccion = plano.Unit
		local blanco = { Centro = anterior, Direccion = direccion, Radio = bola.Size.X / 2, YaSalio = true }
		if info.control:Reproducir(blanco, function(punto)
			ImpactoGolf.Mostrar(punto, direccion)
		end) then
			info.ultimoSwing = ahora
		end
	end
end)

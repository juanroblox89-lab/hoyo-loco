-- Ciclo de la partida: esperar jugadores, jugar N hoyos, podio, repetir.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Nombres = require(Compartido:WaitForChild("Nombres"))
local Bolas = require(script.Parent:WaitForChild("Bolas"))
local Greybox = require(script.Parent:WaitForChild("Greybox"))
local Ragdoll = require(script.Parent:WaitForChild("Ragdoll"))
local Objetos = require(script.Parent:WaitForChild("Objetos"))
local Entrenamiento = require(script.Parent:WaitForChild("Entrenamiento"))

-- Remotos
local remotos = ReplicatedStorage:FindFirstChild(Nombres.CarpetaRemotos) or Instance.new("Folder")
remotos.Name = Nombres.CarpetaRemotos
remotos.Parent = ReplicatedStorage
local function remoto(nombre: string): RemoteEvent
	local r = remotos:FindFirstChild(nombre) or Instance.new("RemoteEvent")
	r.Name = nombre
	r.Parent = remotos
	return r :: RemoteEvent
end
local remTirar = remoto(Nombres.RemotoTirar)
local remCarga = remotos:FindFirstChild(Nombres.RemotoCarga) or Instance.new("UnreliableRemoteEvent")
remCarga.Name = Nombres.RemotoCarga
remCarga.Parent = remotos
local function cargaValida(c: any): number
	if typeof(c) ~= "number" or c ~= c then return 0 end
	return math.clamp(c, 0, 1)
end
;(remCarga :: UnreliableRemoteEvent).OnServerEvent:Connect(function(jugador, tipo, valor)
	local char = jugador.Character
	if not char then return end
	if tipo ~= "Empujar" and tipo ~= "Tirarse" then tipo = nil end
	char:SetAttribute(Nombres.AtributoCargaTipo, tipo)
	char:SetAttribute(Nombres.AtributoCargaValor, if tipo then cargaValida(valor) else nil)
end)
local remEstado = remoto(Nombres.RemotoEstado)

remTirar.OnServerEvent:Connect(function(jugador, direccion, potencia)
	Bolas.tirar(jugador, direccion, potencia)
end)

-- Empujar y tirarse (físicas graciosas)
local remEmpujar = remoto(Nombres.RemotoEmpujar)
local remTirarse = remoto(Nombres.RemotoTirarse)
local ultimoEmpuje: { [Player]: number } = {}
local ultimoTirarse: { [Player]: number } = {}

remEmpujar.OnServerEvent:Connect(function(jugador, carga)
	local char = jugador.Character
	local raiz = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not raiz or Ragdoll.estaTumbado(char) then return end
	local ahora = os.clock()
	if ahora - (ultimoEmpuje[jugador] or 0) < Config.EmpujeEspera then return end
	ultimoEmpuje[jugador] = ahora
	carga = cargaValida(carga)
	char:SetAttribute(Nombres.AtributoCargaTipo, nil)
	char:SetAttribute(Nombres.AtributoEmpujeHasta, workspace:GetServerTimeNow() + 0.25)
	local fuerza = Config.EmpujeFuerza * (Config.EmpujeFuerzaMin + (Config.EmpujeFuerzaMax - Config.EmpujeFuerzaMin) * carga)
	local frente = Vector3.new(raiz.CFrame.LookVector.X, 0, raiz.CFrame.LookVector.Z).Unit
	local objetivos: { Model } = Entrenamiento.munecos()
	for _, otro in Players:GetPlayers() do
		if otro ~= jugador and otro.Character then table.insert(objetivos, otro.Character) end
	end
	for _, c in objetivos do
		local r = c:FindFirstChild("HumanoidRootPart") :: BasePart?
		if r and not Ragdoll.estaTumbado(c) then
			local hacia = r.Position - raiz.Position
			local plano = Vector3.new(hacia.X, 0, hacia.Z)
			if plano.Magnitude <= Config.EmpujeAlcance and plano.Magnitude > 0.1 and plano.Unit:Dot(frente) > 0.4 then
				Ragdoll.tumbar(c, Config.EmpujeDuracion, plano.Unit * fuerza + Vector3.new(0, 14 + 12 * carga, 0))
			end
		end
	end
end)

remTirarse.OnServerEvent:Connect(function(jugador, motivo, velocidad)
	local carga = cargaValida(velocidad)
	local char = jugador.Character
	if not char or Ragdoll.estaTumbado(char) then return end
	if motivo == "caida" then
		if typeof(velocidad) == "number" and velocidad >= Config.CaidaVelocidad then
			Ragdoll.tumbar(char, 1.8, nil)
		end
		return
	end
	local ahora = os.clock()
	if ahora - (ultimoTirarse[jugador] or 0) < Config.TirarseEspera then return end
	ultimoTirarse[jugador] = ahora
	char:SetAttribute(Nombres.AtributoCargaTipo, nil)
	local raiz = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local frente = if raiz then raiz.CFrame.LookVector else Vector3.zero
	local plano = Vector3.new(frente.X, 0, frente.Z)
	local avance = Config.TirarseMin + (Config.TirarseMax - Config.TirarseMin) * carga
	Ragdoll.tumbar(char, Config.TirarseDuracion + 0.8 * carga, plano * avance + Vector3.new(0, 4 + 20 * carga, 0))
end)

local remUsar = remoto(Nombres.RemotoUsarObjeto)
remUsar.OnServerEvent:Connect(function(jugador)
	local usado = Objetos.usar(jugador)
	if usado then
		remEstado:FireAllClients({ fase = "Objeto", jugador = jugador.DisplayName, objeto = usado })
	end
end)

Players.PlayerRemoving:Connect(function(j)
	ultimoEmpuje[j] = nil
	ultimoTirarse[j] = nil
end)

-- Puntos
local function puntosDe(jugador: Player): IntValue
	local ls = jugador:FindFirstChild("leaderstats")
	if not ls then
		ls = Instance.new("Folder")
		ls.Name = "leaderstats"
		ls.Parent = jugador
		local p = Instance.new("IntValue")
		p.Name = "Puntos"
		p.Parent = ls
	end
	return ls:FindFirstChild("Puntos") :: IntValue
end
Players.PlayerAdded:Connect(puntosDe)
for _, j in Players:GetPlayers() do puntosDe(j) end

local estadoActual = {}
local function anunciar(estado)
	estadoActual = estado
	remEstado:FireAllClients(estado)
end
Players.PlayerAdded:Connect(function(j) remEstado:FireClient(j, estadoActual) end)

local function hoyosOrdenados(): { Model }
	local lista = {}
	for _, h in workspace:WaitForChild(Nombres.CarpetaHoyos):GetChildren() do
		if h:IsA("Model") and h:FindFirstChild(Nombres.PiezaTee) and h:FindFirstChild(Nombres.PiezaCopa) then
			table.insert(lista, h)
		end
	end
	table.sort(lista, function(a, b) return (a:GetAttribute("Orden") or 0) < (b:GetAttribute("Orden") or 0) end)
	return lista
end

local function llevarAlTee(jugador: Player, tee: BasePart, i: number)
	local char = jugador.Character
	local raiz = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not raiz then return end
	local lado = ((i - 1) % 5 - 2) * 1.8
	raiz.CFrame = tee.CFrame * CFrame.new(-1.5, 3, lado) * CFrame.Angles(0, math.rad(-90), 0)
end

local function jugarHoyo(n: number, total: number, hoyo: Model)
	local tee = hoyo:FindFirstChild(Nombres.PiezaTee) :: BasePart
	local copa = hoyo:FindFirstChild(Nombres.PiezaCopa) :: BasePart
	local jugadores = Players:GetPlayers()
	local llegaron: { Player } = {}

	Bolas.alTerminar(function(jugador, tiros)
		table.insert(llegaron, jugador)
		local puesto = #llegaron
		local pts = Config.PuntosPorPuesto[puesto] or Config.PuntosPorPuesto[#Config.PuntosPorPuesto]
		puntosDe(jugador).Value += pts
		remEstado:FireAllClients({ fase = "Llegada", jugador = jugador.DisplayName, userId = jugador.UserId, puesto = puesto, tiros = tiros, puntos = pts, copa = copa.Position })
	end)

	for i, j in jugadores do
		llevarAlTee(j, tee, i)
		local lado = ((i - 1) % 5 - 2) * 1.8
		Bolas.crear(j, (tee.CFrame * CFrame.new(1, tee.Size.Y / 2, lado)).Position, copa)
	end

	Objetos.iniciarHoyo(hoyo)
	local fin = workspace:GetServerTimeNow() + Config.DuracionHoyo
	anunciar({ fase = "Jugando", hoyo = n, total = total, fin = fin })
	while workspace:GetServerTimeNow() < fin and #llegaron < #jugadores do
		task.wait(0.25)
		jugadores = Players:GetPlayers()
	end
	Bolas.alTerminar(function() end)
	Bolas.quitarTodas()
	Objetos.terminarHoyo()
end

local function tabla()
	local filas = {}
	for _, j in Players:GetPlayers() do
		table.insert(filas, { nombre = j.DisplayName, puntos = puntosDe(j).Value })
	end
	table.sort(filas, function(a, b) return a.puntos > b.puntos end)
	return filas
end

Greybox.crear()
Entrenamiento.crear()
Players.PlayerAdded:Connect(Entrenamiento.alEntrar)

while true do
	Entrenamiento.activarPractica() -- bola de práctica y muñecos mientras se espera
	while #Players:GetPlayers() < Config.JugadoresMinimos do
		anunciar({ fase = "Esperando", faltan = Config.JugadoresMinimos - #Players:GetPlayers() })
		task.wait(1)
	end
	anunciar({ fase = "Preparando", fin = workspace:GetServerTimeNow() + Config.EsperaAntesDeRonda })
	task.wait(Config.EsperaAntesDeRonda)

	Entrenamiento.desactivarPractica()
	for _, j in Players:GetPlayers() do puntosDe(j).Value = 0 end
	Objetos.limpiarJugadores()
	local hoyos = hoyosOrdenados()
	local total = math.min(Config.HoyosPorRonda, #hoyos)
	for n = 1, total do
		jugarHoyo(n, total, hoyos[n])
		if n < total then
			anunciar({ fase = "Entre", hoyo = n, total = total, tabla = tabla(), fin = workspace:GetServerTimeNow() + Config.PausaEntreHoyos })
			task.wait(Config.PausaEntreHoyos)
		end
	end
	-- Los tres primeros festejan en el podio (pose en Acciones.client.luau)
	local orden = Players:GetPlayers()
	table.sort(orden, function(a, b) return puntosDe(a).Value > puntosDe(b).Value end)
	for i, j in orden do
		if i <= 3 and j.Character then j.Character:SetAttribute(Nombres.AtributoCelebra, i) end
	end
	anunciar({ fase = "Podio", tabla = tabla(), fin = workspace:GetServerTimeNow() + Config.DuracionPodio })
	task.wait(Config.DuracionPodio)
	for _, j in Players:GetPlayers() do
		if j.Character then j.Character:SetAttribute(Nombres.AtributoCelebra, nil) end
	end
	for _, j in Players:GetPlayers() do Entrenamiento.llevarAlLobby(j) end
end

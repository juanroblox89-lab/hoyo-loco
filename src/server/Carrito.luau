-- Carrito de golf en el lobby: súbete (siéntate en el asiento), W/S acelera y frena,
-- A/D gira. Si atropellas a alguien (jugador o muñeco) a buena velocidad, sale volando.
-- Física simple y estable: el servidor fija la velocidad horizontal y el giro cada
-- frame, así el carrito no vuelca ni se traba con el borde.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Ragdoll = require(script.Parent:WaitForChild("Ragdoll"))

local Carrito = {}

type Estado = { modelo: Model, chasis: BasePart, asiento: VehicleSeat, casa: CFrame, vel: number }
local carritos: { Estado } = {}
local ultimoGolpe: { [Model]: number } = {}

local function parte(m: Model, nombre: string, tam: Vector3, cf: CFrame, color: Color3, base: BasePart?)
	local p = Instance.new("Part")
	p.Name = nombre
	p.Size = tam
	p.CFrame = cf
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Massless = base ~= nil
	p.Parent = m
	if base then
		local w = Instance.new("WeldConstraint")
		w.Part0 = base
		w.Part1 = p
		w.Parent = p
	end
	return p
end

-- `casa`: posición en el piso; el frente del carrito mira hacia el LookVector de `casa`.
function Carrito.crear(padre: Instance, casa: CFrame): Model
	local m = Instance.new("Model")
	m.Name = "Carrito"
	local blanco = Color3.fromRGB(235, 235, 235)
	local gris = Color3.fromRGB(110, 110, 115)
	local base = casa * CFrame.new(0, 1.3, 0)
	local chasis = parte(m, "Chasis", Vector3.new(5, 1, 8), base, blanco)
	chasis.CustomPhysicalProperties = PhysicalProperties.new(2, 0, 0, 100, 100) -- sin fricción: se desliza parejo
	m.PrimaryPart = chasis
	for _, x in { -2.6, 2.6 } do
		for _, z in { -2.8, 2.8 } do
			local r = parte(m, "Rueda", Vector3.new(0.6, 1.6, 1.6), base * CFrame.new(x, -0.5, z), Color3.fromRGB(40, 40, 45), chasis)
			r.Shape = Enum.PartType.Cylinder
			r.CanCollide = false
		end
	end
	parte(m, "Respaldo", Vector3.new(4.4, 2, 0.6), base * CFrame.new(0, 1.5, 1.2), gris, chasis)
	parte(m, "Techo", Vector3.new(5, 0.3, 5), base * CFrame.new(0, 4.7, 0), blanco, chasis).CanCollide = false
	for _, x in { -2.2, 2.2 } do
		for _, z in { -2.2, 2.2 } do
			parte(m, "Poste", Vector3.new(0.25, 4, 0.25), base * CFrame.new(x, 2.7, z), gris, chasis).CanCollide = false
		end
	end
	local asiento = Instance.new("VehicleSeat")
	asiento.Name = "Asiento"
	asiento.Size = Vector3.new(4, 0.6, 2)
	asiento.CFrame = base * CFrame.new(0, 0.8, 0.2)
	asiento.Color = gris
	asiento.Massless = true
	asiento.MaxSpeed = 0 -- la velocidad la pone este módulo, no el motor de Roblox
	asiento.Torque = 0
	asiento.HeadsUpDisplay = false
	asiento.Parent = m
	local w = Instance.new("WeldConstraint")
	w.Part0 = chasis
	w.Part1 = asiento
	w.Parent = asiento
	m.Parent = padre
	chasis:SetNetworkOwner(nil)

	local e: Estado = { modelo = m, chasis = chasis, asiento = asiento, casa = casa, vel = 0 }
	table.insert(carritos, e)

	chasis.Touched:Connect(function(otra)
		local char = otra.Parent
		if not char or not char:IsA("Model") then return end
		local hum = char:FindFirstChildOfClass("Humanoid")
		if not hum or (asiento.Occupant and asiento.Occupant.Parent == char) then return end
		local v = chasis.AssemblyLinearVelocity
		local plano = Vector3.new(v.X, 0, v.Z)
		if plano.Magnitude < Config.CarritoAtropello or Ragdoll.estaTumbado(char) then return end
		if (ultimoGolpe[char] or 0) > os.clock() - 1 then return end
		ultimoGolpe[char] = os.clock()
		Ragdoll.tumbar(char, Config.RagdollBolaDuracion, plano * 1.4 + Vector3.new(0, 28, 0))
	end)
	return m
end

local function enCasa(e: Estado)
	e.vel = 0
	e.chasis.AssemblyLinearVelocity = Vector3.zero
	e.chasis.AssemblyAngularVelocity = Vector3.zero
	e.modelo:PivotTo(e.casa * CFrame.new(0, 1.3, 0))
end

RunService.Heartbeat:Connect(function(dt)
	for _, e in carritos do
		if not e.chasis.Parent then continue end
		local acel, giro = e.asiento.ThrottleFloat, e.asiento.SteerFloat
		if not e.asiento.Occupant then acel, giro = 0, 0 end
		local prueba = e.asiento:GetAttribute("Prueba") -- Vector2(acel, giro) para probar sin teclado
		if typeof(prueba) == "Vector2" then acel, giro = prueba.X, prueba.Y end
		local objetivo = acel * (if acel >= 0 then Config.CarritoVelocidad else Config.CarritoVelocidad * 0.5)
		local paso = (if objetivo == 0 then Config.CarritoFreno else Config.CarritoAceleracion) * dt
		e.vel += math.clamp(objetivo - e.vel, -paso, paso)
		local cf = e.chasis.CFrame
		local l = cf.LookVector
		local f = Vector3.new(l.X, 0, l.Z)
		if f.Magnitude < 0.1 then f = Vector3.new(0, 0, -1) end
		f = f.Unit
		-- Siempre derecho: si se inclinó (rampa, choque), se endereza.
		if cf.UpVector.Y < 0.95 then
			e.chasis.CFrame = CFrame.lookAt(cf.Position, cf.Position + f)
		end
		local vy = math.min(e.chasis.AssemblyLinearVelocity.Y, 5) -- que no salte al chocar
		e.chasis.AssemblyLinearVelocity = f * e.vel + Vector3.new(0, vy, 0)
		-- Gira más cuanto más rápido va (y al revés en reversa), como un auto de verdad
		local factor = math.clamp(math.abs(e.vel) / 8, 0, 1) * math.sign(e.vel)
		e.chasis.AssemblyAngularVelocity = Vector3.new(0, -giro * Config.CarritoGiro * factor, 0)
	end
end)

-- Si se cae del mapa o queda abandonado lejos, vuelve a su lugar.
task.spawn(function()
	while true do
		task.wait(3)
		for _, e in carritos do
			local p = e.chasis.Position
			if p.Y < -20 or (not e.asiento.Occupant and (p - e.casa.Position).Magnitude > 120) then enCasa(e) end
		end
	end
end)

-- Baja a todos (antes de llevar a los jugadores al hoyo) y devuelve los carritos.
function Carrito.bajarTodos()
	for _, e in carritos do
		local ocupante = e.asiento.Occupant
		if ocupante then
			local soldadura = e.asiento:FindFirstChild("SeatWeld")
			if soldadura then soldadura:Destroy() end
			ocupante.Sit = false
		end
		enCasa(e)
	end
end

return Carrito

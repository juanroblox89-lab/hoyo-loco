-- Cajas de objetos: aparecen sobre el campo del hoyo; quien toca una (sin objeto en mano)
-- recibe uno al azar y lo usa con Q o el botón USAR.
-- Objetos: Iman (tu bola va hacia la copa), Humo (nube que tapa la vista),
-- Rafaga (empuja bolas y tumba jugadores cerca), Congelar (la bola rival más cercana queda en hielo).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Compartido = ReplicatedStorage:WaitForChild("Compartido")
local Config = require(Compartido:WaitForChild("Config"))
local Nombres = require(Compartido:WaitForChild("Nombres"))
local Bolas = require(script.Parent:WaitForChild("Bolas"))
local Ragdoll = require(script.Parent:WaitForChild("Ragdoll"))

local Objetos = {}

local LISTA = { "Iman", "Humo", "Rafaga", "Congelar" }
local COLOR_CAJA = Color3.fromRGB(255, 209, 72)

local carpeta = workspace:FindFirstChild(Nombres.CarpetaCajas) or Instance.new("Folder")
carpeta.Name = Nombres.CarpetaCajas
carpeta.Parent = workspace

local rng = Random.new()
local hoyoActual: Model? = nil
local activo = false
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Include

local function puntoAlAzar(hoyo: Model): Vector3?
	local cf, tam = hoyo:GetBoundingBox()
	rayParams.FilterDescendantsInstances = { hoyo }
	for _ = 1, 12 do
		local x = rng:NextNumber(-tam.X / 2 + 10, tam.X / 2 - 14)
		local z = rng:NextNumber(-tam.Z / 2 + 2.5, tam.Z / 2 - 2.5)
		local arriba = (cf * CFrame.new(x, tam.Y / 2 + 5, z)).Position
		local hit = workspace:Raycast(arriba, Vector3.new(0, -(tam.Y + 10), 0), rayParams)
		if hit and hit.Instance.Name ~= Nombres.PiezaCopa and not hit.Instance:GetAttribute(Nombres.AtributoAgua)
			and hit.Normal.Y > 0.9 and hit.Instance.CanCollide then
			return hit.Position
		end
	end
	return nil
end

local function crearCaja()
	if not activo or not hoyoActual then return end
	local pos = puntoAlAzar(hoyoActual)
	if not pos then return end
	local caja = Instance.new("Part")
	caja.Name = "CajaObjeto"
	caja.Anchored = true
	caja.CanCollide = false
	caja.Size = Vector3.new(2, 2, 2)
	caja.Color = COLOR_CAJA
	caja.Material = Enum.Material.SmoothPlastic
	caja.CFrame = CFrame.new(pos + Vector3.new(0, 1.6, 0))
	caja:SetAttribute("Base", caja.CFrame.Position)
	for _, cara in Enum.NormalId:GetEnumItems() do
		local g = Instance.new("SurfaceGui")
		g.Face = cara
		g.CanvasSize = Vector2.new(100, 100)
		local t = Instance.new("TextLabel")
		t.Size = UDim2.fromScale(1, 1)
		t.BackgroundTransparency = 1
		t.Text = "?"
		t.TextScaled = true
		t.Font = Enum.Font.GothamBlack
		t.TextColor3 = Color3.fromRGB(40, 40, 45)
		t.Parent = g
		g.Parent = caja
	end
	caja.Touched:Connect(function(otra)
		if not caja.Parent then return end
		local jugador = Players:GetPlayerFromCharacter(otra.Parent)
		if not jugador or jugador:GetAttribute(Nombres.AtributoObjeto) then return end
		jugador:SetAttribute(Nombres.AtributoObjeto, LISTA[rng:NextInteger(1, #LISTA)])
		caja:Destroy()
		task.delay(Config.CajaReaparece, crearCaja)
	end)
	caja.Parent = carpeta
end

-- Giro suave de las cajas (solo visual)
RunService.Heartbeat:Connect(function()
	local t = os.clock()
	for _, c in carpeta:GetChildren() do
		local base = c:GetAttribute("Base")
		if typeof(base) == "Vector3" then
			c.CFrame = CFrame.new(base + Vector3.new(0, math.sin(t * 2) * 0.25, 0)) * CFrame.Angles(0, t * 1.5, 0)
		end
	end
end)

local function nube(pos: Vector3)
	local n = Instance.new("Part")
	n.Name = "Humo"
	n.Shape = Enum.PartType.Ball
	n.Anchored = true
	n.CanCollide = false
	n.CanQuery = false
	n.CanTouch = false
	n.Size = Vector3.one * Config.HumoRadio * 2
	n.CFrame = CFrame.new(pos)
	n.Color = Color3.fromRGB(200, 200, 205)
	n.Material = Enum.Material.SmoothPlastic
	n.Transparency = 0.15
	n.CastShadow = false
	n.Parent = workspace
	local humo = Instance.new("Smoke")
	humo.Size = Config.HumoRadio
	humo.Opacity = 0.4
	humo.RiseVelocity = 1
	humo.Color = Color3.fromRGB(220, 220, 225)
	humo.Parent = n
	task.delay(Config.HumoDuracion, function() n:Destroy() end)
end

function Objetos.usar(jugador: Player)
	local objeto = jugador:GetAttribute(Nombres.AtributoObjeto)
	local char = jugador.Character
	local raiz = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not objeto or not raiz or Ragdoll.estaTumbado(char) then return end
	jugador:SetAttribute(Nombres.AtributoObjeto, nil)

	if objeto == "Iman" then
		Bolas.iman(jugador, Config.ImanDuracion)
	elseif objeto == "Humo" then
		-- La nube sale 10 studs delante tuyo.
		local frente = raiz.Position + raiz.CFrame.LookVector * 10
		nube(frente)
	elseif objeto == "Rafaga" then
		Bolas.rafaga(jugador, raiz.Position, Config.RafagaRadio, Config.RafagaFuerza)
		for _, otro in Players:GetPlayers() do
			local c = otro.Character
			local r = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
			if otro ~= jugador and r and not Ragdoll.estaTumbado(c) then
				local d = r.Position - raiz.Position
				local plano = Vector3.new(d.X, 0, d.Z)
				if plano.Magnitude <= Config.RafagaRadio / 2 and plano.Magnitude > 0.1 then
					Ragdoll.tumbar(c, 1.5, plano.Unit * 50 + Vector3.new(0, 18, 0))
				end
			end
		end
	elseif objeto == "Congelar" then
		Bolas.congelarCercana(jugador, raiz.Position, Config.CongelarDuracion)
	end
	return objeto
end

function Objetos.iniciarHoyo(hoyo: Model)
	Objetos.terminarHoyo()
	hoyoActual = hoyo
	activo = true
	for _ = 1, Config.CajasPorHoyo do crearCaja() end
end

function Objetos.terminarHoyo()
	activo = false
	hoyoActual = nil
	carpeta:ClearAllChildren()
end

function Objetos.limpiarJugadores()
	for _, j in Players:GetPlayers() do j:SetAttribute(Nombres.AtributoObjeto, nil) end
end

return Objetos

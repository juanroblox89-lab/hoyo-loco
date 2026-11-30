-- Hoyos de prueba en gris. Se usan solo si Workspace.Hoyos está vacío;
-- cuando lleguen los hoyos de arte, este módulo deja de correr solo.
local Nombres = require(game:GetService("ReplicatedStorage"):WaitForChild("Compartido"):WaitForChild("Nombres"))

local Greybox = {}

local GRIS = Color3.fromRGB(163, 162, 165)
local GRIS_OSCURO = Color3.fromRGB(110, 110, 115)

local function pieza(padre: Instance, nombre: string, tamano: Vector3, cf: CFrame, color: Color3?, material: Enum.Material?)
	local p = Instance.new("Part")
	p.Name = nombre
	p.Anchored = true
	p.Size = tamano
	p.CFrame = cf
	p.Color = color or GRIS
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = padre
	return p
end

-- Recta de largo L sobre el eje X, ancho 12, con el agujero cerca del final.
local function crearHoyo(orden: number, origen: Vector3, largo: number, extras: (Model, Vector3, number) -> ())
	local m = Instance.new("Model")
	m.Name = "Hoyo_" .. orden
	m:SetAttribute("Orden", orden)

	local y = origen.Y - 0.5 -- el piso queda con la cara de arriba en origen.Y
	local function en(x: number, yy: number, z: number) return CFrame.new(origen + Vector3.new(x, yy, z)) end
	local gx = largo - 10 -- centro del agujero

	pieza(m, "Piso", Vector3.new(gx - 1, 1, 12), en((gx - 1) / 2, -0.5, 0))
	pieza(m, "Piso", Vector3.new(largo - gx - 1, 1, 12), en(gx + 1 + (largo - gx - 1) / 2, -0.5, 0))
	pieza(m, "Piso", Vector3.new(2, 1, 5), en(gx, -0.5, 3.5))
	pieza(m, "Piso", Vector3.new(2, 1, 5), en(gx, -0.5, -3.5))
	pieza(m, "FondoCopa", Vector3.new(2, 0.4, 2), en(gx, -1.7, 0), GRIS_OSCURO)

	local copa = pieza(m, Nombres.PiezaCopa, Vector3.new(1.8, 1, 1.8), en(gx, -1, 0))
	copa.Transparency = 1
	copa.CanCollide = false

	local asta = pieza(m, "Asta", Vector3.new(0.2, 7, 0.2), en(gx, 2, 0.8), Color3.new(1, 1, 1))
	asta.CanCollide = false
	local bandera = pieza(m, "Bandera", Vector3.new(0.1, 1.4, 2), en(gx, 4.6, 1.8), Color3.fromRGB(255, 111, 97))
	bandera.CanCollide = false

	-- Bordes
	pieza(m, "Borde", Vector3.new(largo + 2, 2, 1), en(largo / 2, 0.5, 6.5), GRIS_OSCURO)
	pieza(m, "Borde", Vector3.new(largo + 2, 2, 1), en(largo / 2, 0.5, -6.5), GRIS_OSCURO)
	pieza(m, "Borde", Vector3.new(1, 2, 12), en(-0.5, 0.5, 0), GRIS_OSCURO)
	pieza(m, "Borde", Vector3.new(1, 2, 12), en(largo + 0.5, 0.5, 0), GRIS_OSCURO)

	local tee = pieza(m, Nombres.PiezaTee, Vector3.new(4, 0.2, 10), en(3, 0.1, 0), Color3.fromRGB(120, 200, 120))
	tee.CanCollide = false

	extras(m, origen, largo)
	m.Parent = workspace:FindFirstChild(Nombres.CarpetaHoyos)
	return m
end

function Greybox.crear()
	local carpeta = workspace:FindFirstChild(Nombres.CarpetaHoyos)
	if not carpeta then
		carpeta = Instance.new("Folder")
		carpeta.Name = Nombres.CarpetaHoyos
		carpeta.Parent = workspace
	end
	if #carpeta:GetChildren() > 0 then return end

	-- 1: recta simple con un obstáculo en el medio
	crearHoyo(1, Vector3.new(0, 20, 0), 60, function(m, o)
		pieza(m, "Obstaculo", Vector3.new(2, 2, 6), CFrame.new(o + Vector3.new(30, 1, -2)), GRIS_OSCURO)
	end)

	-- 2: rampa y arena
	crearHoyo(2, Vector3.new(0, 20, 40), 80, function(m, o)
		local rampa = Instance.new("WedgePart")
		rampa.Name = "Rampa"
		rampa.Anchored = true
		rampa.Size = Vector3.new(10, 2, 8)
		rampa.CFrame = CFrame.new(o + Vector3.new(30, 1, 0)) * CFrame.Angles(0, math.rad(90), 0)
		rampa.Color = GRIS
		rampa.Parent = m
		local arena = pieza(m, "Arena", Vector3.new(14, 0.1, 12), CFrame.new(o + Vector3.new(48, 0.05, 0)), Color3.fromRGB(235, 220, 180), Enum.Material.Sand)
		arena.CustomPhysicalProperties = PhysicalProperties.new(0.7, 2, 0, 100, 1)
	end)

	-- 3: agua en el medio; hay que pasarla por la rampa
	crearHoyo(3, Vector3.new(0, 20, 80), 90, function(m, o)
		local rampa = Instance.new("WedgePart")
		rampa.Name = "Rampa"
		rampa.Anchored = true
		rampa.Size = Vector3.new(12, 2.5, 8)
		rampa.CFrame = CFrame.new(o + Vector3.new(34, 1.25, 0)) * CFrame.Angles(0, math.rad(90), 0)
		rampa.Color = GRIS
		rampa.Parent = m
		local agua = pieza(m, "Agua", Vector3.new(14, 0.1, 12), CFrame.new(o + Vector3.new(48, 0.05, 0)), Color3.fromRGB(64, 206, 201), Enum.Material.Glass)
		agua.Transparency = 0.3
		agua.CanCollide = false
		agua:SetAttribute(Nombres.AtributoAgua, true)
	end)
end

return Greybox

-- Animación local de decorados. Las piezas no tienen interacción con la bola.
local RunService = game:GetService("RunService")
if not RunService:IsClient() then return end

local paisaje = workspace:WaitForChild("PaisajeVivo", 15)
if not paisaje then return end

local animados = {}
local function registrar(objeto)
	local nombre = objeto.Name
	if objeto:IsA("Model") and objeto.PrimaryPart then
		if nombre:match("^Flota_") or nombre:match("^Gira_") then
			local base = objeto:GetPivot()
			animados[objeto] = { base = base, modo = string.sub(nombre, 1, 4), fase = (base.X + base.Z * 1.37) * 0.22 }
		end
	elseif objeto:IsA("BasePart") and nombre:match("^Pulso_") then
		local base = objeto.CFrame
		animados[objeto] = { base = base, modo = "Puls", fase = (base.X + base.Z * 1.37) * 0.22 }
	end
end
for _, objeto in ipairs(paisaje:GetDescendants()) do registrar(objeto) end

local acumulado = 0
local conexion
conexion = RunService.PreRender:Connect(function(dt)
	if not paisaje:IsDescendantOf(workspace) then conexion:Disconnect(); return end
	acumulado += dt
	if acumulado < 1 / 24 then return end
	acumulado %= 1 / 24
	local camara = workspace.CurrentCamera
	if not camara then return end
	local ahora = os.clock()
	for objeto, info in pairs(animados) do
		if not objeto:IsDescendantOf(paisaje) then animados[objeto] = nil; continue end
		local base = info.base
		local distancia = camara.CFrame.Position - base.Position
		if distancia:Dot(distancia) > 115 ^ 2 then continue end
		local fase = ahora + info.fase
		if info.modo == "Gira" then
			objeto:PivotTo(base * CFrame.Angles(0, 0, -fase * 0.62))
		elseif info.modo == "Puls" then
			objeto.CFrame = base + Vector3.new(math.cos(fase * 1.35) * 0.46, math.sin(fase * 1.9) * 0.31, math.sin(fase * 1.35) * 0.44)
			objeto.Transparency = 0.15 + (1 + math.sin(fase * 2.4)) * 0.31
		else
			local barco = objeto.Name == "Flota_Barquita"
			local amplitud = if barco then 0.16 else 0.42
			local altura = math.sin(fase * (if barco then 1.85 else 1.45)) * amplitud
			local inclinacion = math.sin(fase * 1.6) * (if barco then 0.085 else 0.045)
			objeto:PivotTo(base * CFrame.new(0, altura, 0) * CFrame.Angles(inclinacion * 0.55, inclinacion, inclinacion))
		end
	end
end)

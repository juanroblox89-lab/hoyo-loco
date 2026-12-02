-- Animación visual, sin entrada ni física de juego. Compatible con rigs Roblox estándar R6/R15.
local RunService = game:GetService("RunService")
local SwingGolf = {}

local PREPARADA = 0.16
local IMPACTO = 0.25
local FIN = 0.90
local E = CFrame.identity
local function r(x, y, z)
	return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
end

-- Grados respecto a los ejes del padre: cintura, hombros, codos y agarre.
local poses = {
	{0,          { 3,   4,  0}, {17,  0,  8}, {  6,  0, -6}, {-8,  0,  0}, {-10, 0, 0}, { 13,  0,  4}},
	{PREPARADA,  {-5,  34, -9}, {-6, 23, 84}, { 20,-10, 10}, {-35, 0,  0}, {-18, 0, 0}, {-12,  4, 47}},
	{IMPACTO,    { 8,  -8,  3}, {24, -8, 12}, { 17,  6,-17}, {-3,  0,  0}, {-16, 0, 0}, { 20,  0, 10}},
	{0.42,       {-2, -39, 11}, {48,-24,-58}, { -5, 12,-30}, {-32, 0,  0}, {-24, 0, 0}, { 30,-18,-53}},
	{0.55,       {-3, -36,  8}, {45,-20,-51}, { -6, 10,-23}, {-25, 0,  0}, {-21, 0, 0}, { 27,-13,-44}},
	{FIN,        { 0,   0,  0}, { 0,  0,  0}, {  0,  0,  0}, { 0,  0,  0}, {  0, 0, 0}, {  0,  0,  0}},
}

for _, pose in ipairs(poses) do
	for i = 2, #pose do pose[i] = r(table.unpack(pose[i])) end
end

local function enTiempo(t, canal)
	for i = 2, #poses do
		local a, b = poses[i - 1], poses[i]
		if t <= b[1] then
			local m = math.clamp((t - a[1]) / (b[1] - a[1]), 0, 1)
			-- Deja el cruce del impacto casi lineal; suaviza la anticipación y la vuelta al reposo.
			if i == 2 or i >= 5 then m = m * m * (3 - 2 * m) end
			return a[canal]:Lerp(b[canal], m)
		end
	end
	return E
end

local function piezas(junta)
	if junta:IsA("Motor6D") then return junta.Part0, junta.Part1, junta.C0, junta.C1 end
	local a, b = junta.Attachment0, junta.Attachment1
	if a and b and a.Parent and b.Parent and a.Parent:IsA("BasePart") and b.Parent:IsA("BasePart") then
		return a.Parent, b.Parent, a.CFrame, b.CFrame
	end
	return nil, nil, E, E
end

local function enEjesDelPadre(junta, rot)
	local _, _, c0 = piezas(junta)
	local marco = c0.Rotation
	return marco:Inverse() * rot * marco
end

local function rotarEntre(a, b)
	local u, v = a.Unit, b.Unit
	local eje = u:Cross(v)
	local coseno = math.clamp(u:Dot(v), -1, 1)
	if eje.Magnitude < 1e-5 then
		if coseno > 0 then return E end
		eje = u:Cross(if math.abs(u.Y) < 0.9 then Vector3.yAxis else Vector3.xAxis)
	end
	return CFrame.fromAxisAngle(eje.Unit, math.acos(coseno))
end

-- Devuelve un controlador por personaje. Llamar desde cliente para vista local.
function SwingGolf.Preparar(personaje, plantilla)
	local mano = personaje:FindFirstChild("RightHand") or personaje:FindFirstChild("Right Arm")
	local humanoid = personaje:FindFirstChildOfClass("Humanoid")
	if not mano or not mano:IsA("BasePart") or not humanoid then return nil end

	local porPieza = {}
	for _, d in ipairs(personaje:GetDescendants()) do
		if d:IsA("Motor6D") or d:IsA("AnimationConstraint") then
			local padre, hija = piezas(d)
			if padre and hija and padre ~= hija and padre:IsDescendantOf(personaje) and hija:IsDescendantOf(personaje) then
				porPieza[hija] = d
			end
		end
	end

	local palo = plantilla:Clone()
	local handle = palo:FindFirstChild("Handle")
	local cara = palo:FindFirstChild("CaraImpacto")
	if not handle or not handle:IsA("BasePart") or not cara or not cara:IsA("BasePart") then
		palo:Destroy()
		return nil
	end
	local manoR6 = mano.Name == "Right Arm"
	local agarre = mano:FindFirstChild("RightGripAttachment")
	local altura = if manoR6 then -mano.Size.Y / 2 + 0.12 else -mano.Size.Y * 0.12
	local baseAgarre = if agarre and agarre:IsA("Attachment") then agarre.Position else Vector3.new(0, altura, 0)
	local union = Instance.new("Motor6D")
	union.Name = "AgarrePaloGolf"
	union.Part0, union.Part1 = mano, handle
	union.C0 = CFrame.new(baseAgarre + Vector3.new(0, -0.02, -0.13))
	palo:PivotTo(mano.CFrame * union.C0 * handle.PivotOffset)
	local caraRelativa = handle.CFrame:ToObjectSpace(cara.CFrame)
	union.Parent = handle
	palo.Parent = personaje

	local canales = {[union] = 7}
	local function conectar(canal, nombre, alternativo)
		local pieza = personaje:FindFirstChild(nombre)
		if not pieza and alternativo then pieza = personaje:FindFirstChild(alternativo) end
		local junta = pieza and porPieza[pieza]
		if junta then canales[junta] = canal end
		return junta
	end
	-- En R6 la cintura es la raíz: no inclinar las piernas ni la colisión del avatar.
	conectar(2, "UpperTorso")
	local hombro = conectar(3, "RightUpperArm", "Right Arm")
	conectar(4, "LeftUpperArm", "Left Arm")
	conectar(5, "RightLowerArm")
	conectar(6, "LeftLowerArm")
	local estado = {Palo = palo}
	local activo, destruido = nil, false
	local puntoCara = (caraRelativa * CFrame.new(0, 0, -cara.Size.Z / 2)).Position

	local function poseDelMotor(junta, canal, t)
		return enEjesDelPadre(junta, enTiempo(t, canal))
	end

	local function marcoDe(pieza, ajustes, nivel)
		local junta = porPieza[pieza]
		if not junta or nivel >= 10 then return pieza.CFrame end
		local padre, _, c0, c1 = piezas(junta)
		if not padre then return pieza.CFrame end
		return marcoDe(padre, ajustes, nivel + 1) * c0 * (ajustes[junta] or junta.Transform) * c1:Inverse()
	end

	local function marcoAgarre(ajustes)
		return marcoDe(mano, ajustes, 0) * union.C0
	end

	-- Ajuste geométrico: hombro→mano y mano→cara conservan su longitud.
	local function apuntar(ajustes, objetivo, fuerza)
		if not hombro then return end
		local padre, _, c0 = piezas(hombro)
		if not padre then return end
		local marco = marcoDe(padre, ajustes, 0) * c0
		local manoActual = marcoAgarre(ajustes).Position
		local brazo = manoActual - marco.Position
		local hacia = objetivo - marco.Position
		local larga, corta, distancia = brazo.Magnitude, puntoCara.Magnitude, hacia.Magnitude
		if math.min(larga, distancia, corta) < 0.001 then return end
		if distancia > larga + corta + 0.06 or distancia < math.abs(larga - corta) - 0.06 then return end
		local eje = hacia.Unit
		local corte = math.clamp((larga * larga + distancia * distancia - corta * corta) / (2 * distancia), -larga, larga)
		local lateral = brazo - eje * brazo:Dot(eje)
		if lateral.Magnitude < 0.001 then
			lateral = eje:Cross(if math.abs(eje.Y) < 0.9 then Vector3.yAxis else Vector3.xAxis)
		end
		local manoObjetivo = eje * corte + lateral.Unit * math.sqrt(math.max(0, larga * larga - corte * corte))
		local ajusteBrazo = rotarEntre(marco:VectorToObjectSpace(brazo), marco:VectorToObjectSpace(manoObjetivo))
		ajustes[hombro] = E:Lerp(ajusteBrazo, fuerza) * ajustes[hombro]
		local agarre = marcoAgarre(ajustes)
		local a = ajustes[union]:VectorToWorldSpace(puntoCara)
		local b = agarre:PointToObjectSpace(objetivo)
		if b.Magnitude > 0.001 then
			ajustes[union] = E:Lerp(rotarEntre(a, b), fuerza) * ajustes[union]
		end
	end

	-- En la demo, la bola empieza donde la pose natural toca con la cara del palo.
	function estado:PuntoImpacto()
		local ajustes = {}
		for junta, canal in pairs(canales) do ajustes[junta] = poseDelMotor(junta, canal, IMPACTO) end
		return (marcoAgarre(ajustes) * ajustes[union]):PointToWorldSpace(puntoCara)
	end

	local function detener()
		if not activo then return end
		activo.conexion:Disconnect()
		for motor, transform in pairs(activo.antes) do
			if motor.Parent then motor.Transform = transform end
		end
		activo = nil
	end

	function estado:Ocupado()
		return activo ~= nil
	end

	-- blanco describe la bola al salir: Centro, Radio y Direccion. Nunca toca su física.
	function estado:Reproducir(blanco, onImpacto)
		if destruido or activo or humanoid.Health <= 0 then return false end
		local objetivo = blanco and (blanco.Centro - blanco.Direccion * blanco.Radio)
		local inicio = if blanco and blanco.YaSalio then 0.12 else 0
		local sesion = {t = inicio, cruzo = false, antes = {}}
		for junta in pairs(canales) do sesion.antes[junta] = junta.Transform end
		activo = sesion
		sesion.conexion = RunService.PreSimulation:Connect(function(dt)
			if not personaje.Parent or not handle.Parent or humanoid.Health <= 0 or personaje:GetAttribute("Ragdoll") then
				detener()
				return
			end
			local t = sesion.t + dt
			-- Con FPS bajo, conserva al menos un cuadro en el punto de contacto.
			local cruza = not sesion.cruzo and t >= IMPACTO
			if cruza then t = IMPACTO end
			if t >= FIN then detener(); return end
			sesion.t = t
			local ajustes = {}
			local peso = math.min(1, t / 0.06, (FIN - t) / 0.22)
			for junta, canal in pairs(canales) do
				if junta.Parent then ajustes[junta] = sesion.antes[junta]:Lerp(poseDelMotor(junta, canal, t), peso) end
			end
			if objetivo then
				local ventana = if t <= IMPACTO then 0.13 else 0.10
				local fuerza = math.clamp(1 - math.abs(t - IMPACTO) / ventana, 0, 1)
				if fuerza > 0 and hombro and ajustes[hombro] then apuntar(ajustes, objetivo, fuerza * fuerza * (3 - 2 * fuerza)) end
			end
			for junta, pose in pairs(ajustes) do junta.Transform = pose end
			if cruza then
				sesion.cruzo = true
				if objetivo and onImpacto and ajustes[union] then
					local punta = (marcoAgarre(ajustes) * ajustes[union]):PointToWorldSpace(puntoCara)
					-- Tolerancia de la cara respecto al borde, no colisión del servidor.
					if (punta - objetivo).Magnitude <= 0.16 then task.defer(onImpacto, objetivo) end
				end
			end
		end)
		return true
	end

	function estado:Destruir()
		destruido = true
		detener()
		palo:Destroy()
	end

	return estado
end

return SwingGolf

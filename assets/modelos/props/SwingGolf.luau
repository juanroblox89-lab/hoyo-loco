-- Animación visual, sin entrada ni física de juego. Compatible con rigs Roblox estándar R6/R15.
local RunService = game:GetService("RunService")
local SwingGolf = {}

local SUBIDA = 0.34
local IMPACTO = 0.58
local FIN = 1.30
local SOLTAR_AGARRE = 1.02
local function suave(t)
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end
local E = CFrame.identity
local function r(x, y, z)
	return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
end

-- Grados en los ejes del padre: cintura, hombro der./izq., codo der./izq., agarre y cuello.
-- El torso cambia de dirección antes que las manos; la muñeca libera el palo al bajar.
local poses = {
	{0,       {-12,   8,  -4}, {24,   4, -16}, {25,  -5,  17}, {10,0,0}, {20,0,0}, {-19,  2,   7}, { 7, -7,  2}},
	{0.12,    {-14,  23,  -7}, {26,  -4,  -2}, {24,   0,  27}, {19,0,0}, {25,0,0}, {-24,  5,  17}, { 9,-20,  5}},
	{SUBIDA,  { -7,  44,  -9}, {42, -21,  61}, {54,   5,  34}, {55,0,0}, {17,0,0}, {-58,-12,  46}, { 4,-35,  7}},
	{0.43,    {-10,  16,  -4}, {37, -17,  37}, {45,   4,  33}, {42,0,0}, {21,0,0}, {-43,-10,  35}, { 7,-15,  3}},
	{IMPACTO, {-17, -15,   5}, {19,   5, -17}, {24,   6,  17}, { 8,0,0}, {15,0,0}, { 10,  1,  -4}, { 8, 10, -4}},
	{0.75,    { -6, -42,   8}, {58,  22, -53}, {55, -13,  -3}, {41,0,0}, {34,0,0}, { 48, 19, -43}, { 3, 20, -7}},
	{0.94,    {  1, -48,   7}, {68,  25, -54}, {62, -19,  -8}, {72,0,0}, {52,0,0}, { 49, 22, -76}, {-2,  9, -5}},
	{SOLTAR_AGARRE, { 1,-43,6}, {64,22,-50}, {56,-17,-7}, {68,0,0}, {46,0,0}, { 45,18,-67}, {-2,7,-4}},
	{FIN,     {  0,   0,   0}, { 0,   0,   0}, { 0,   0,   0}, { 0,0,0}, { 0,0,0}, {  0,  0,   0}, { 0,  0,  0}},
}

for _, pose in ipairs(poses) do
	for i = 2, #pose do pose[i] = r(table.unpack(pose[i])) end
end

local function enTiempo(t, canal)
	for i = 2, #poses do
		local a, b = poses[i - 1], poses[i]
		if t <= b[1] then
			local m = math.clamp((t - a[1]) / (b[1] - a[1]), 0, 1)
			-- Deja que el palo acelere al bajar y mantenga velocidad al cruzar la bola.
			if i == 2 or i >= 7 then
				m = suave(m)
			elseif i == 3 then
				m = 1 - (1 - m) ^ 2
			elseif i == 4 then
				m = m ^ 2
			end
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
	local hombroIzq = conectar(4, "LeftUpperArm", "Left Arm")
	conectar(5, "RightLowerArm")
	local codoIzq = conectar(6, "LeftLowerArm")
	conectar(8, "Head")
	local manoIzq = personaje:FindFirstChild("LeftHand") or personaje:FindFirstChild("Left Arm")
	local referenciaIzq = manoIzq and manoIzq:FindFirstChild("LeftGripAttachment")
	local palmaIzq = if referenciaIzq and referenciaIzq:IsA("Attachment") then referenciaIzq.Position
		elseif manoIzq and manoIzq:IsA("BasePart") then Vector3.new(0, -manoIzq.Size.Y * (if manoR6 then 0.43 else 0.12), 0)
		else Vector3.zero
	-- Agarre diestro: la mano izquierda va más arriba en el mango.
	local palmaSuperior = Vector3.new(0, 0.22, 0.04)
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

	local function marcoJunta(junta, ajustes)
		local padre, _, c0 = piezas(junta)
		return padre and (marcoDe(padre, ajustes, 0) * c0)
	end

	local function guiar(junta, ajustes, desde, hacia, fuerza)
		local marco = marcoJunta(junta, ajustes)
		if not marco then return end
		local a, b = marco:PointToObjectSpace(desde), marco:PointToObjectSpace(hacia)
		if math.min(a.Magnitude, b.Magnitude) < 0.001 then return end
		ajustes[junta] = E:Lerp(rotarEntre(a, b), fuerza) * ajustes[junta]
	end

	local function sostenerConIzquierda(ajustes, fuerza)
		if not manoIzq or not manoIzq:IsA("BasePart") or not hombroIzq or not ajustes[hombroIzq] then return end
		local hombroCF = marcoJunta(hombroIzq, ajustes)
		if not hombroCF then return end
		local objetivo = (marcoAgarre(ajustes) * ajustes[union]):PointToWorldSpace(palmaSuperior)
		local palma = marcoDe(manoIzq, ajustes, 0):PointToWorldSpace(palmaIzq)
		local codoCF = codoIzq and ajustes[codoIzq] and marcoJunta(codoIzq, ajustes)
		if not codoCF then
			-- R6: sin articulación de codo. Alinea el brazo sin estirarlo.
			guiar(hombroIzq, ajustes, palma, objetivo, fuerza)
			return
		end

		local centro = hombroCF.Position
		local brazo = codoCF.Position - centro
		local largo, antebrazo = brazo.Magnitude, (palma - codoCF.Position).Magnitude
		local delta = objetivo - centro
		if math.min(largo, antebrazo, delta.Magnitude) < 0.002 then return end
		local eje = delta.Unit
		local distancia = math.clamp(delta.Magnitude, math.abs(largo - antebrazo) + 0.001, largo + antebrazo - 0.001)
		local avance = (largo * largo + distancia * distancia - antebrazo * antebrazo) / (2 * distancia)
		local lateral = brazo - eje * brazo:Dot(eje)
		if lateral.Magnitude < 0.02 then lateral = -hombroCF.RightVector + Vector3.new(0, -1, 0) end
		lateral -= eje * lateral:Dot(eje)
		if lateral.Magnitude < 0.001 then lateral = eje:Cross(if math.abs(eje.Y) < 0.9 then Vector3.yAxis else Vector3.xAxis) end
		local codoObjetivo = centro + eje * avance + lateral.Unit * math.sqrt(math.max(0, largo * largo - avance * avance))
		guiar(hombroIzq, ajustes, codoCF.Position, codoObjetivo, fuerza)
		local palmaNueva = marcoDe(manoIzq, ajustes, 0):PointToWorldSpace(palmaIzq)
		guiar(codoIzq, ajustes, palmaNueva, centro + eje * distancia, fuerza)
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

	local carga
	local function puedeAnimar()
		return not destruido and personaje.Parent and handle.Parent and humanoid.Health > 0
			and not personaje:GetAttribute("Ragdoll")
	end

	local function terminarCarga(restaurar)
		local previa = carga
		if not previa then return nil end
		carga = nil
		previa.conexion:Disconnect()
		if restaurar then
			for junta, pose in pairs(previa.antes) do
				if junta.Parent then junta.Transform = pose end
			end
		end
		return previa
	end

	-- nil espera brevemente el tiro; si no llega, devuelve el palo a reposo.
	function estado:Cargar(potencia)
		if potencia == nil then
			if carga and carga.objetivo ~= nil then
				carga.objetivo = nil
				carga.tiempoSoltado = 0
			end
			return
		end
		if activo or not puedeAnimar() then return end
		potencia = math.clamp(potencia, 0, 1)
		if carga then carga.objetivo = potencia; return end
		local sesion = {objetivo = potencia, nivel = 0, edad = 0, antes = {}, pose = {}}
		for junta in pairs(canales) do sesion.antes[junta] = junta.Transform end
		carga = sesion
		sesion.conexion = RunService.PreSimulation:Connect(function(dt)
			if not puedeAnimar() then terminarCarga(true); return end
			sesion.edad += dt
			local peso = suave(sesion.edad / 0.16)
			if sesion.objetivo ~= nil then
				sesion.nivel += (sesion.objetivo - sesion.nivel) * (1 - math.exp(-dt * 22))
			else
				sesion.tiempoSoltado += dt
				peso *= 1 - suave((sesion.tiempoSoltado - 0.24) / 0.17)
				if peso <= 0 then terminarCarga(true); return end
			end
			local t = SUBIDA * (0.12 + 0.88 * sesion.nivel)
			local ajustes = {}
			for junta, canal in pairs(canales) do
				if junta.Parent then ajustes[junta] = sesion.antes[junta]:Lerp(poseDelMotor(junta, canal, t), peso) end
			end
			if ajustes[union] then sostenerConIzquierda(ajustes, peso) end
			for junta, pose in pairs(ajustes) do junta.Transform = pose end
			sesion.pose = ajustes
		end)
	end

	-- blanco describe la bola al salir: Centro, Radio y Direccion. Nunca toca su física.
	function estado:Reproducir(blanco, onImpacto)
		if activo or not puedeAnimar() then return false end
		local previa = terminarCarga(false)
		local objetivo = blanco and (blanco.Centro - blanco.Direccion * blanco.Radio)
		local yaSalio = blanco and blanco.YaSalio
		local inicio = if yaSalio then SUBIDA else 0
		local sesion = {t = inicio, tiempoVisible = 0, cruzo = false, antes = {}}
		for junta in pairs(canales) do
			sesion.antes[junta] = if previa then previa.antes[junta] else junta.Transform
		end
		activo = sesion
		sesion.conexion = RunService.PreSimulation:Connect(function(dt)
			if not personaje.Parent or not handle.Parent or humanoid.Health <= 0 or personaje:GetAttribute("Ragdoll") then
				detener()
				return
			end
			sesion.tiempoVisible += dt
			local ritmo = if yaSalio and not sesion.cruzo then 2.4 else 1
			local t = sesion.t + dt * ritmo
			-- Con FPS bajo, conserva al menos un cuadro en el punto de contacto.
			local cruza = not sesion.cruzo and t >= IMPACTO
			if cruza then t = IMPACTO end
			if t >= FIN then detener(); return end
			sesion.t = t
			local ajustes = {}
			local peso = math.min(suave(sesion.tiempoVisible / 0.075), suave((FIN - t) / 0.22))
			for junta, canal in pairs(canales) do
				if junta.Parent then ajustes[junta] = sesion.antes[junta]:Lerp(poseDelMotor(junta, canal, t), peso) end
			end
			if objetivo then
				local ventana = if t <= IMPACTO then 0.13 else 0.10
				local fuerza = math.clamp(1 - math.abs(t - IMPACTO) / ventana, 0, 1)
				if fuerza > 0 and hombro and ajustes[hombro] then apuntar(ajustes, objetivo, fuerza * fuerza * (3 - 2 * fuerza)) end
			end
			local pesoAgarre = suave(sesion.tiempoVisible / 0.11) * suave((SOLTAR_AGARRE - t) / 0.12)
			if pesoAgarre > 0 and ajustes[union] then sostenerConIzquierda(ajustes, pesoAgarre) end
			local enlace = if previa and not cruza then suave(sesion.tiempoVisible / 0.085) else 1
			if enlace < 1 then
				for junta, pose in pairs(ajustes) do
					local origen = previa.pose[junta] or previa.antes[junta]
					if origen then ajustes[junta] = origen:Lerp(pose, enlace) end
				end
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
		terminarCarga(true)
		detener()
		palo:Destroy()
	end

	return estado
end

return SwingGolf

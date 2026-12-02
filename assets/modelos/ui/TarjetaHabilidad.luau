-- Decora el botón de habilidad existente; no registra otro comando de uso.
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Tarjeta = {}
local rgb = Color3.fromRGB
local datos = {
	Iman = {"IMÁN", "Atrae tu bola hacia la copa. Busca una línea sin agua.", "+", rgb(112, 200, 255)},
	Humo = {"HUMO", "Tapa la vista delante de ti. Úsalo en un paso estrecho.", "~", rgb(215, 186, 251)},
	Rafaga = {"RÁFAGA", "Empuja bolas rivales y tumba a jugadores muy cerca.", ">", rgb(121, 245, 187)},
	Congelar = {"CONGELAR", "Inmoviliza unos segundos la bola rival más cercana.", "*", rgb(157, 231, 255)},
}

local function texto(padre, y, alto, size, font)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Position = UDim2.fromOffset(48, y)
	t.Size = UDim2.new(1, -57, 0, alto)
	t.Font = font
	t.TextSize = size
	t.TextColor3 = rgb(247, 245, 253)
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.Parent = padre
	return t
end

function Tarjeta.Montar(boton)
	boton.Name = "TarjetaHabilidad"
	boton.AnchorPoint = Vector2.new(0, 1)
	boton.Position = UDim2.new(0, 12, 1, -117)
	boton.Size = UDim2.new(0.44, 0, 0, 101)
	boton.BackgroundColor3 = rgb(35, 27, 55)
	boton.BackgroundTransparency = 0.08
	boton.TextTransparency = 1
	local limite = Instance.new("UISizeConstraint")
	limite.MinSize = Vector2.new(156, 101)
	limite.MaxSize = Vector2.new(240, 101)
	limite.Parent = boton
	local borde = Instance.new("UIStroke")
	borde.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	borde.Thickness = 1.4
	borde.Parent = boton
	local insignia = texto(boton, 12, 31, 23, Enum.Font.GothamBlack)
	insignia.Position = UDim2.fromOffset(10, 11)
	insignia.Size = UDim2.fromOffset(30, 30)
	insignia.TextXAlignment = Enum.TextXAlignment.Center
	insignia.TextColor3 = rgb(35, 27, 55)
	insignia.BackgroundTransparency = 0
	Instance.new("UICorner", insignia).CornerRadius = UDim.new(0, 8)
	local titulo = texto(boton, 7, 19, 14, Enum.Font.GothamBlack)
	local detalle = texto(boton, 27, 49, 12, Enum.Font.GothamMedium)
	detalle.TextWrapped = true
	detalle.TextYAlignment = Enum.TextYAlignment.Top
	local uso = texto(boton, 78, 15, 11, Enum.Font.GothamBold)
	local escala = Instance.new("UIScale")
	escala.Parent = boton
	local function actualizarTecla(input)
		uso.Text = if input == Enum.UserInputType.Touch then "TOCA PARA USAR"
			elseif string.find(input.Name, "Gamepad", 1, true) then "B · USAR" else "Q · USAR"
	end
	actualizarTecla(UserInputService:GetLastInputType())
	local cambio = UserInputService.LastInputTypeChanged:Connect(actualizarTecla)
	boton.Destroying:Connect(function() cambio:Disconnect() end)
	local anterior
	local entrada
	return function(objeto)
		local ficha = datos[objeto]
		if entrada then entrada:Cancel() end
		if ficha then
			local color = ficha[4]
			titulo.Text, detalle.Text, insignia.Text = ficha[1], ficha[2], ficha[3]
			borde.Color, titulo.TextColor3, uso.TextColor3, insignia.BackgroundColor3 = color, color, color, color
			if objeto ~= anterior then
				escala.Scale = 0.94
				entrada = TweenService:Create(escala, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Scale = 1})
				entrada:Play()
			end
		end
		boton.Visible = ficha ~= nil
		anterior = objeto
	end
end

return Tarjeta

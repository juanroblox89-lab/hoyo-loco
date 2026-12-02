-- Dirección horizontal desde la bola al punto bajo el cursor. No envía tiros.
local UserInputService = game:GetService("UserInputService")
local PunteriaCursor = {}
local ALCANCE = 550

local function horizontal(v)
	return Vector3.new(v.X, 0, v.Z)
end

local function direccion(base, camara, cursor, excluir)
	local frente = horizontal(camara.CFrame.LookVector)
	local habitual = if frente.Magnitude > 0.01 then frente.Unit else Vector3.xAxis
	if not base or not cursor then return habitual end
	local rayo = camara:ViewportPointToRay(cursor.X, cursor.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = excluir
	local impacto = workspace:Raycast(rayo.Origin, rayo.Direction * ALCANCE, params)
	local punto = if impacto then impacto.Position else rayo.Origin + rayo.Direction * ALCANCE
	if not impacto and math.abs(rayo.Direction.Y) > 0.001 then
		local t = (base.Y - rayo.Origin.Y) / rayo.Direction.Y
		if t >= 0 and t < ALCANCE then punto = rayo.Origin + rayo.Direction * t end
	end
	local hacia = horizontal(punto - base)
	return if hacia.Magnitude > 0.05 then hacia.Unit else habitual
end

function PunteriaCursor.Direccion(bola, camara, excluir)
	if not camara then return Vector3.xAxis end
	local cursor
	if bola and UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
		and UserInputService.MouseBehavior == Enum.MouseBehavior.Default then
		cursor = UserInputService:GetMouseLocation()
	end
	return direccion(bola and bola.Position, camara, cursor, excluir)
end

return PunteriaCursor

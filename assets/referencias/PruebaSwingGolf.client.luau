-- Demo local independiente; no se carga en el proyecto principal.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local jugador = Players.LocalPlayer
local SwingGolf = require(ReplicatedStorage:WaitForChild("SwingGolf"))
local ImpactoGolf = require(ReplicatedStorage:WaitForChild("ImpactoGolf"))
local modelo = ReplicatedStorage:WaitForChild("PaloGolf")
local personaje = jugador.Character or jugador.CharacterAdded:Wait()
local raiz = personaje:WaitForChild("HumanoidRootPart")
local humanoid = personaje:WaitForChild("Humanoid")
local mano = if humanoid.RigType == Enum.HumanoidRigType.R15 then "RightHand" else "Right Arm"
personaje:WaitForChild(mano)
raiz.Anchored = true

local control = SwingGolf.Preparar(personaje, modelo)
assert(control, "No se pudo montar el palo en la mano derecha")

local suelo = workspace:WaitForChild("Suelo")
suelo.Material = Enum.Material.SmoothPlastic
suelo.Color = Color3.fromRGB(107, 163, 83)

local frente = raiz.CFrame.LookVector
local derecha = raiz.CFrame.RightVector
local direccion = (frente + derecha * 0.26).Unit
local camara = workspace.CurrentCamera
camara.CameraType = Enum.CameraType.Scriptable
camara.FieldOfView = 41
camara.CFrame = CFrame.lookAt(raiz.Position + frente * 9 + derecha * 8 + Vector3.new(0, 3.8, 0), raiz.Position + frente * 1.2 - Vector3.new(0, 0.35, 0))

local bola = Instance.new("Part")
bola.Name = "BolaDePrueba"
bola.Shape = Enum.PartType.Ball
bola.Size = Vector3.one
bola.Color = Color3.fromRGB(255, 241, 196)
bola.Material = Enum.Material.SmoothPlastic
bola.Anchored = true
bola.CanCollide = false
bola.CanTouch = false
bola.CanQuery = false
bola.Parent = workspace

local gui = Instance.new("ScreenGui")
gui.Name = "PruebaSwingGolf"
gui.Parent = jugador:WaitForChild("PlayerGui")
local boton = Instance.new("TextButton")
boton.AnchorPoint = Vector2.new(0.5, 1)
boton.Position = UDim2.new(0.5, 0, 1, -36)
boton.Size = UDim2.fromOffset(224, 52)
boton.Text = "Tirar"
boton.BackgroundColor3 = Color3.fromRGB(235, 106, 87)
boton.TextColor3 = Color3.fromRGB(35, 26, 31)
boton.TextSize = 23
boton.Font = Enum.Font.GothamBold
boton.Parent = gui
Instance.new("UICorner", boton).CornerRadius = UDim.new(0, 14)

local function prepararBola()
	-- Desplaza el centro medio stud: el borde de la bola recibe el golpe.
	bola.Position = control:PuntoImpacto() + direccion * (bola.Size.X / 2)
end
prepararBola()

local ocupado = false
boton.Activated:Connect(function()
	if ocupado then return end
	ocupado = true
	boton.Text = "Swing…"
	prepararBola()
	local inicio = bola.Position
	local enVuelo = false
	local arranco = control:Reproducir({ Centro = inicio, Direccion = direccion, Radio = bola.Size.X / 2 }, function(punto)
		enVuelo = true
		ImpactoGolf.Mostrar(punto, direccion)
		local alto = inicio + direccion * 6 + Vector3.new(0, 2, 0)
		local lejos = inicio + direccion * 13
		lejos = Vector3.new(lejos.X, 0.5, lejos.Z)
		local subida = TweenService:Create(bola, TweenInfo.new(0.29, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Position = alto})
		local bajada = TweenService:Create(bola, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Position = lejos})
		subida:Play()
		subida.Completed:Wait()
		bajada:Play()
		bajada.Completed:Wait()
		enVuelo = false
	end)
	if arranco then
		repeat task.wait() until not control:Ocupado() and not enVuelo
	end
	prepararBola()
	boton.Text = "Tirar"
	ocupado = false
end)

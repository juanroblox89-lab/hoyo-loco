# Compilación local de revisión. No edita src, default.project.json ni publica.
param([ValidatePattern('^[A-Za-z0-9_]+\.rbxlx$')][string]$Salida = 'HoyoLoco_Principal_Integrado.rbxlx', [string]$Rojo, [string]$CompiladorLuau)
$ErrorActionPreference = 'Stop'
$repo = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '../..')).Path
if (-not $Rojo) { $Rojo = (Get-Command rojo -ErrorAction SilentlyContinue).Source }
if (-not $Rojo) { $Rojo = Join-Path $env:USERPROFILE '.rokit/tool-storage/rojo-rbx/rojo/7.4.4/rojo.exe' }
Push-Location -LiteralPath $repo
try {
    if ((git rev-parse --show-toplevel) -ne $repo.Replace('\','/') -or (git branch --show-current) -ne 'arte') { throw 'Ejecutar en la raíz del repo de Hoyo Loco, rama arte.' }
    $dest = Join-Path $repo $Salida
    git check-ignore -q -- $Salida
    if ($LASTEXITCODE -ne 0 -or (Test-Path -LiteralPath $dest)) { throw "La salida debe estar ignorada y no existir: $dest" }
    $tmp = Join-Path ([IO.Path]::GetTempPath()) ('HoyoLoco-Revision-' + [guid]::NewGuid().ToString('N'))
    $null = New-Item -ItemType Directory -Path $tmp
    $raw = Join-Path $tmp 'Base.rbxlx'
    & $Rojo build default.project.json -o $raw
    if ($LASTEXITCODE) { throw 'Falló Rojo.' }
    $doc = [xml][IO.File]::ReadAllText($raw)
    function Source([string]$clase,[string]$nombre) {
        $n = @($doc.SelectNodes("//Item[@class='$clase'][Properties/string[@name='Name']='$nombre']/Properties/*[@name='Source']"))
        if ($n.Count -ne 1) { throw "No hay una fuente única: $nombre" }
        $n[0]
    }
    function Cambiar([string]$text,[string]$old,[string]$new,[string]$label) {
        $old = $old.Replace("`r`n", "`n"); $new = $new.Replace("`r`n", "`n")
        $offset = $text.IndexOf($old, [StringComparison]::Ordinal)
        if ($offset -lt 0 -or $text.IndexOf($old, $offset + $old.Length, [StringComparison]::Ordinal) -ge 0) { throw "El punto de integración cambió: $label. Revisar con lógica." }
        $text.Substring(0,$offset) + $new + $text.Substring($offset+$old.Length)
    }
    function Contenedor([string]$clase,[string]$nombre,[string]$ref) {
        if($doc.SelectSingleNode("//Item[@referent='$ref']")){throw "Referente ocupado: $ref"}
        $n = $doc.CreateElement('Item'); $n.SetAttribute('class',$clase); $n.SetAttribute('referent',$ref)
        $n.InnerXml = '<Properties><string name="Name">' + $nombre + '</string></Properties>'
        $n
    }
    $world = $doc.SelectSingleNode("/roblox/Item[@class='Workspace']")
    if (-not $world) { $world = $doc.DocumentElement.AppendChild((Contenedor 'Workspace' 'Workspace' 'PrincipalWorkspace')) }
    if ($world.SelectSingleNode("Item[Properties/string[@name='Name']='Hoyos']")) { throw 'Workspace.Hoyos ya existe; no se reemplaza.' }
    $folder = $world.AppendChild((Contenedor 'Folder' 'Hoyos' 'PrincipalHoyos'))
    $campo = $doc.SelectSingleNode("/roblox/Item[@class='ReplicatedStorage']/Item[Properties/string[@name='Name']='Assets']/Item[Properties/string[@name='Name']='campo']")
    if (-not $campo) { throw 'Rojo no encontró Assets.campo.' }
    $orden = 0
    foreach ($nombre in 'Hoyo_IslaCaramelo','Hoyo_CanonRebote','Hoyo_JardinLuna') {
        $orden++
        $m = $campo.SelectSingleNode("Item[@class='Model'][Properties/string[@name='Name']='$nombre']")
        if (-not $m -or -not $m.SelectSingleNode("Item[@class='Part'][Properties/string[@name='Name']='Tee']") -or -not $m.SelectSingleNode("Item[@class='Part'][Properties/string[@name='Name']='Copa']")) { throw "Hoyo inválido: $nombre" }
        $a = [Convert]::FromBase64String($m.SelectSingleNode("Properties/BinaryString[@name='AttributesSerialize']").InnerText)
        if ($a.Length -ne 22 -or [BitConverter]::ToUInt32($a,0) -ne 1 -or [BitConverter]::ToUInt32($a,4) -ne 5 -or [Text.Encoding]::UTF8.GetString($a,8,5) -ne 'Orden' -or $a[13] -ne 6 -or [BitConverter]::ToDouble($a,14) -ne $orden) { throw "Orden inválido: $nombre" }
        $null = $folder.AppendChild($m)
    }

    # Separado de Hoyos: los decorados no amplían los límites para generar cajas.
    if ($world.SelectSingleNode("Item[Properties/string[@name='Name']='PaisajeVivo']")) { throw 'Workspace.PaisajeVivo ya existe.' }
    $vistas = $world.AppendChild((Contenedor 'Folder' 'PaisajeVivo' 'PrincipalPaisajeVivo'))
    foreach ($nombre in 'Vista_IslaCaramelo','Vista_CanonRebote','Vista_JardinLuna','Vista_Lobby','Vista_Vecindarios') {
        $m = $campo.SelectSingleNode("Item[@class='Model'][Properties/string[@name='Name']='$nombre']")
        if (-not $m) { throw "Falta el decorado: $nombre" }
        $piezas = @($m.SelectNodes(".//Item[@class='Part']"))
        if (-not $piezas.Count) { throw "Decorado sin piezas: $nombre" }
        foreach ($pieza in $piezas) {
            foreach ($flag in 'CanCollide','CanTouch','CanQuery','CastShadow') {
                if ($pieza.SelectSingleNode("Properties/bool[@name='$flag']").InnerText -ne 'false') { throw "Pieza decorativa con $flag activo: $nombre" }
            }
            if ($pieza.SelectSingleNode("Properties/bool[@name='Anchored']").InnerText -ne 'true') { throw "Pieza decorativa sin anclar: $nombre" }
        }
        $null = $vistas.AppendChild($m)
    }

    $control = Source 'LocalScript' 'Control'
    $c = $control.InnerText.Replace("`r`n","`n")
    $antes = @'
local function direccionCamara(): Vector3
	local v = camara.CFrame.LookVector
	local plano = Vector3.new(v.X, 0, v.Z)
	return if plano.Magnitude > 0.01 then plano.Unit else Vector3.new(1, 0, 0)
end
'@
    $despues = @'
local PunteriaCursor = require(ReplicatedStorage:WaitForChild("Assets"):WaitForChild("ui"):WaitForChild("PunteriaCursor"))
local function direccionTiro(bola: BasePart?): Vector3
	local excluir = { carpetaBolas }
	if jugador.Character then table.insert(excluir, jugador.Character) end
	return PunteriaCursor.Direccion(bola, workspace.CurrentCamera, excluir)
end
'@
    $c = Cambiar $c $antes $despues 'cursor: módulo'
    $c = Cambiar $c 'remTirar:FireServer(direccionCamara(), potenciaActual())' 'remTirar:FireServer(direccionTiro(miBola()), potenciaActual())' 'cursor: lanzamiento'
    $c = Cambiar $c 'local function dibujarTrayectoria(bola: BasePart, potencia: number)' 'local function dibujarTrayectoria(bola: BasePart, potencia: number, d: Vector3)' 'cursor: trayectoria'
    $c = Cambiar $c "`n`tlocal d = direccionCamara()`n" "`n" 'cursor: vista previa'
    $c = Cambiar $c "`n`t`tlocal d = direccionCamara()`n" "`n" 'cursor: flecha'
    $antes = @'
RunService.RenderStepped:Connect(function()
	local bola = miBola()
	local listo = puedeTirar(bola)
	if bola and listo and cargando then
		dibujarTrayectoria(bola, potenciaActual())
'@
    $despues = @'
local personajeConCarga: Model? = nil
local function actualizarCargaGolf(personaje: Model?, potencia: number?)
	if personajeConCarga and (personajeConCarga ~= personaje or potencia == nil) then
		personajeConCarga:SetAttribute("CargaGolfVisual", nil)
		personajeConCarga = nil
	end
	if personaje and potencia ~= nil then
		personajeConCarga = personaje
		local redondeada = math.round(potencia * 100) / 100
		if personaje:GetAttribute("CargaGolfVisual") ~= redondeada then
			personaje:SetAttribute("CargaGolfVisual", redondeada)
		end
	end
end

RunService.RenderStepped:Connect(function()
	local bola = miBola()
	local listo = puedeTirar(bola)
	local char = jugador.Character
	local poseActiva = listo and cargando and char and not char:GetAttribute(Nombres.AtributoRagdoll)
	actualizarCargaGolf(char, if poseActiva then potenciaActual() else nil)
	local d = if listo then direccionTiro(bola) else Vector3.xAxis
	if bola and listo and cargando then
		dibujarTrayectoria(bola, potenciaActual(), d)
'@
    $c = Cambiar $c $antes $despues 'carga y dirección de la guía'
    $antes = @'
local function mostrarObjeto()
	local o = jugador:GetAttribute(Nombres.AtributoObjeto)
	objetoTxt.Visible = o ~= nil
	local tecla = if UserInputService.TouchEnabled then "tocar" else "Q"
	objetoTxt.Text = if o then (NOMBRE_OBJETO[o] or o) .. "  __PUNTO_MEDIO__  " .. tecla else ""
end
'@
    $antes = $antes.Replace('__PUNTO_MEDIO__', [string][char]0x00B7)
    $despues = @'
local tarjetaHabilidad = require(ReplicatedStorage:WaitForChild("Assets"):WaitForChild("ui"):WaitForChild("TarjetaHabilidad"))
local actualizarFicha = tarjetaHabilidad.Montar(objetoTxt)
local function mostrarObjeto()
	actualizarFicha(jugador:GetAttribute(Nombres.AtributoObjeto))
end
'@
    $c = Cambiar $c $antes $despues 'tarjeta de habilidad sobre el boton existente'
    $control.InnerText = $c

    $partida = Source 'Script' 'Partida'
    $p = $partida.InnerText.Replace("`r`n","`n")
    $antes = @'
	local usado = Objetos.usar(jugador)
	if usado then
		remEstado:FireAllClients({ fase = "Objeto", jugador = jugador.DisplayName, objeto = usado })
	end
'@
    $despues = @'
	local char = jugador.Character
	local raiz = char and char:FindFirstChild("HumanoidRootPart")
	local centro = if raiz and raiz:IsA("BasePart") then raiz.Position else nil
	local usado = Objetos.usar(jugador)
	if usado then
		remEstado:FireAllClients({ fase = "Objeto", jugador = jugador.DisplayName, objeto = usado,
			userId = jugador.UserId, centro = centro })
	end
'@
    $partida.InnerText = Cambiar $p $antes $despues 'origen visual de la habilidad'

    $bolas = Source 'ModuleScript' 'Bolas'
    $b = $bolas.InnerText.Replace("`r`n","`n")
    $setup = @'
carpeta.Parent = workspace

-- Sólo revisión local: conservar contacto con el campo y los muñecos.
local PhysicsService = game:GetService("PhysicsService")
local GRUPO_BOLA, GRUPO_JUGADOR = "HoyoLoco_Bola", "HoyoLoco_Jugador"
for _, grupo in { GRUPO_BOLA, GRUPO_JUGADOR } do
	if not PhysicsService:IsCollisionGroupRegistered(grupo) then PhysicsService:RegisterCollisionGroup(grupo) end
end
PhysicsService:CollisionGroupSetCollidable(GRUPO_BOLA, GRUPO_JUGADOR, false)
local function marcarPersonaje(char: Model)
	local function marcar(pieza: Instance)
		if pieza:IsA("BasePart") then pieza.CollisionGroup = GRUPO_JUGADOR end
	end
	char.DescendantAdded:Connect(marcar)
	for _, pieza in char:GetDescendants() do marcar(pieza) end
end
local function observarJugador(jugador: Player)
	jugador.CharacterAdded:Connect(marcarPersonaje)
	if jugador.Character then marcarPersonaje(jugador.Character) end
end
Players.PlayerAdded:Connect(observarJugador)
for _, jugador in Players:GetPlayers() do observarJugador(jugador) end

local golfImpactoVisual = Instance.new("RemoteEvent")
golfImpactoVisual.Name = "GolfImpactoVisual"
golfImpactoVisual.Parent = ReplicatedStorage
'@
    $b = Cambiar $b 'carpeta.Parent = workspace' $setup 'grupos y aviso'
    $b = Cambiar $b 'rayParams.FilterType = Enum.RaycastFilterType.Exclude' "rayParams.FilterType = Enum.RaycastFilterType.Exclude`nrayParams.CollisionGroup = GRUPO_BOLA" 'raycast de suelo'
    $b = Cambiar $b 'bola.Parent = carpeta' "bola.CollisionGroup = GRUPO_BOLA`n`tbola.Parent = carpeta" 'asignar bola'
    $b = Cambiar $b "local char = otra.Parent`n`t`tlocal hum" "local char = otra.Parent`n`t`tlocal modelo = char`n`t`twhile modelo and modelo ~= workspace do`n`t`t`tif modelo:IsA(`"Model`") and Players:GetPlayerFromCharacter(modelo) then return end`n`t`t`tmodelo = modelo.Parent`n`t`tend`n`t`tlocal hum" 'no tumbar jugadores'
    $impulso = 'e.bola.AssemblyLinearVelocity = dir * velocidad'
    $b = Cambiar $b $impulso ('local centroGolpe = e.bola.Position' + "`n`t" + $impulso + "`n`t" + 'golfImpactoVisual:FireAllClients(jugador.UserId, centroGolpe, plano, e.bola.Size.X / 2)') 'impacto tras validar tiro'
    $bolas.InnerText = $b

    foreach ($nombre in 'RayosIman','EfectosHabilidades','EstiloCaricatura','PaloGolfVisual','PaisajeVivo') {
        if ($doc.SelectSingleNode("//Item[@class='Script'][Properties/string[@name='Name']='$nombre']/Properties/token[@name='RunContext']").InnerText -ne '2') { throw "No quedó como script de cliente: $nombre" }
    }
    if ($CompiladorLuau) {
        foreach ($n in $doc.SelectNodes("//Item[Properties/*[@name='Source']]/Properties")) {
            $nombre = $n.SelectSingleNode("string[@name='Name']").InnerText
            $script = Join-Path $tmp 'Validacion.luau'
            [IO.File]::WriteAllText($script,$n.SelectSingleNode("*[@name='Source']").InnerText)
            & $CompiladorLuau $script | Out-Null
            if ($LASTEXITCODE) { throw "Luau rechazó $nombre." }
        }
        'Sintaxis Luau verificada para todos los scripts.'
    }
    # Vista de edición: encuadra el pueblo y el recorrido sin tocar la cámara de juego.
    if (-not $world.SelectSingleNode("Item[@class='Camera']") -and -not $world.SelectSingleNode("Properties/Ref[@name='CurrentCamera']")) {
        $camera = Contenedor 'Camera' 'Camera' 'PrincipalCamaraVista'
        # Cámara en (108, 96, 114), mirando hacia (37, 19, 10).
        $bx = 71.0; $by = 77.0; $bz = 104.0
        $n = [Math]::Sqrt($bx*$bx + $by*$by + $bz*$bz)
        $bx /= $n; $by /= $n; $bz /= $n
        $r = [Math]::Sqrt($bx*$bx + $bz*$bz)
        $rx = $bz/$r; $rz = -$bx/$r
        $ux = $by*$rz; $uy = $bz*$rx-$bx*$rz; $uz = -$by*$rx
        $matriz = @($rx,$ux,$bx,0,$uy,$by,$rz,$uz,$bz)
        $rotacion = for($i = 0; $i -lt 9; $i++) {
            $eje = 'R'+[int][Math]::Floor($i/3)+($i%3)
            '<{0}>{1}</{0}>' -f $eje,$matriz[$i].ToString('0.00000000',[Globalization.CultureInfo]::InvariantCulture)
        }
        $camera.SelectSingleNode('Properties').InnerXml += '<CoordinateFrame name="CFrame"><X>108</X><Y>96</Y><Z>114</Z>'+($rotacion -join '')+'</CoordinateFrame><float name="FieldOfView">48</float><token name="CameraType">5</token>'
        $null = $world.AppendChild($camera)
        $wprops = $world.SelectSingleNode('Properties')
        if (-not $wprops) { $wprops = $world.PrependChild($doc.CreateElement('Properties')) }
        $ref = $doc.CreateElement('Ref'); $ref.SetAttribute('name','CurrentCamera'); $ref.InnerText = 'PrincipalCamaraVista'
        $null = $wprops.AppendChild($ref)
    }

    # Guardar primero en temporal: no compartir una salida parcial y no pisar otra copia.
    $final = Join-Path $tmp 'Final.rbxlx'; $doc.Save($final)
    [IO.File]::Copy($final,$dest,$false)
    "Compilación local: $dest"
} finally { Pop-Location }

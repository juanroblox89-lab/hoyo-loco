-- Ajustes del juego. Todo número que se quiera balancear vive aquí.
local Config = {}

Config.JugadoresMinimos = 1 -- en pruebas basta 1; en el juego real, 2
Config.EsperaAntesDeRonda = 25 -- segundos en el lobby (sala de entrenamiento)
Config.HoyosPorRonda = 3
Config.DuracionHoyo = 90 -- segundos
Config.PausaEntreHoyos = 5
Config.DuracionPodio = 8

-- Tiro
Config.VelocidadMinima = 12 -- studs/s con potencia 0
Config.VelocidadMaxima = 95 -- studs/s con potencia 1
Config.AnguloElevacion = 12 -- grados hacia arriba
Config.DistanciaParaTirar = 9 -- el personaje tiene que estar cerca de su bola
Config.VelocidadDeReposo = 0.6 -- por debajo, la bola se considera quieta
Config.EsperaEntreTiros = 0.6
Config.CicloPotencia = 1.4 -- segundos de 0 a 1 y vuelta
Config.VelocidadCaminar = 16
Config.VelocidadCorrer = 26 -- con Shift
Config.FrenoCesped = 0.3 -- fracción de velocidad que se pierde por segundo rodando
Config.FrenoArena = 3

-- Bola
Config.DiametroBola = 1
Config.AlturaLimite = -40 -- si cae por debajo, vuelve al último lugar seguro

-- Puntos por orden de llegada (1.º, 2.º, ...). Los demás reciben el último valor.
Config.PuntosPorPuesto = { 10, 7, 5, 4, 3, 2, 1 }
Config.PuntosSiNoTermina = 0

-- Colores de bola por orden de llegada al servidor
Config.ColoresBola = {
	Color3.fromRGB(255, 255, 255),
	Color3.fromRGB(255, 111, 97), -- coral
	Color3.fromRGB(255, 209, 72), -- amarillo
	Color3.fromRGB(64, 206, 201), -- turquesa
	Color3.fromRGB(150, 120, 255),
	Color3.fromRGB(120, 220, 110),
	Color3.fromRGB(255, 150, 210),
	Color3.fromRGB(90, 160, 255),
}

-- Ragdoll (físicas graciosas)
Config.RagdollBolaVelocidad = 22 -- una bola más rápida que esto tumba a quien golpea
Config.RagdollBolaDuracion = 1.6
Config.RagdollBolaFuerza = 55
Config.EmpujeAlcance = 6 -- studs hacia adelante
Config.EmpujeFuerza = 60
Config.EmpujeDuracion = 1.8
Config.EmpujeEspera = 2 -- segundos entre empujones
Config.TirarseDuracion = 1.5
Config.TirarseEspera = 3
Config.CaidaVelocidad = 70 -- caer más rápido que esto te tumba al aterrizar
-- Carga (mantener E o R): un toque es flojo, mantener lo hace más fuerte
Config.CargaTiempo = 1.0 -- segundos hasta la carga completa
Config.TirarseMin = 3 -- un toque de R: casi te caes en el lugar
Config.TirarseMax = 48 -- R cargada a tope: clavado largo
Config.EmpujeFuerzaMin = 0.6 -- multiplicadores de EmpujeFuerza
Config.EmpujeFuerzaMax = 1.6
-- Ragdoll "limpio": las articulaciones siguen haciendo un poco de fuerza (no quedan de fideo)
Config.RagdollTorque = 45 -- fuerza que hace cada articulación al caer (más = más rígido)
Config.RagdollFriccion = 12 -- freno de las rótulas (más = menos bamboleo)

-- Cajas de objetos
Config.CajasPorHoyo = 4
Config.CajaReaparece = 12 -- segundos hasta que sale otra caja si se recogió una
Config.ImanDuracion = 3.5
Config.ImanVelocidad = 16 -- velocidad máxima con la que el imán lleva la bola a la copa
Config.HumoDuracion = 6
Config.HumoRadio = 9
Config.RafagaRadio = 22
Config.RafagaFuerza = 45
Config.CongelarDuracion = 3

-- Carrito de golf (lobby)
Config.CarritoVelocidad = 34
Config.CarritoAceleracion = 30 -- studs/s por segundo
Config.CarritoFreno = 40
Config.CarritoGiro = 2.4 -- rad/s a toda velocidad
Config.CarritoAtropello = 14 -- más rápido que esto tumba a quien atropella

return Config

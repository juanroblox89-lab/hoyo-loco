-- Nombres que comparten la lógica y el arte. No renombrar sin avisar en el repo.
return {
	CarpetaRemotos = "Remotos",
	RemotoTirar = "Tirar",
	RemotoEstado = "Estado",
	RemotoEmpujar = "Empujar",
	RemotoTirarse = "Tirarse",
	RemotoUsarObjeto = "UsarObjeto",
	RemotoCarga = "Carga", -- UnreliableRemoteEvent: el cliente avisa que está cargando E o R (para que todos vean la pose)
	AtributoCargaTipo = "CargaTipo", -- en el personaje: "Empujar" | "Tirarse" | nil
	AtributoCargaValor = "CargaValor", -- 0..1
	AtributoEmpujeHasta = "EmpujeHasta", -- hora del servidor hasta la que dura el golpe de brazos
	AtributoCelebra = "Celebra", -- en el personaje durante el podio: 1, 2 o 3
	CarpetaCajas = "Cajas", -- Workspace.Cajas
	AtributoObjeto = "Objeto", -- en el jugador: Iman | Humo | Rafaga | Congelar | nil

	CarpetaHoyos = "Hoyos", -- Workspace.Hoyos: un Model por hoyo, en orden por atributo "Orden"
	CarpetaBolas = "Bolas", -- Workspace.Bolas
	PiezaTee = "Tee", -- dentro de cada hoyo: Part donde salen las bolas
	PiezaCopa = "Copa", -- dentro de cada hoyo: Part que detecta la bola (invisible, dentro del agujero)

	-- Atributos en piezas del campo
	AtributoAgua = "Agua", -- true: la bola vuelve al último lugar seguro
	AtributoDueno = "Dueno", -- UserId del dueño de la bola
	AtributoRagdoll = "Ragdoll", -- en el personaje: true mientras está tumbado
	AtributoImpulso = "RagdollImpulso", -- Vector3 que el cliente aplica al caer
}

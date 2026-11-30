-- Nombres que comparten la lógica y el arte. No renombrar sin avisar en el repo.
return {
	CarpetaRemotos = "Remotos",
	RemotoTirar = "Tirar",
	RemotoEstado = "Estado",

	CarpetaHoyos = "Hoyos", -- Workspace.Hoyos: un Model por hoyo, en orden por atributo "Orden"
	CarpetaBolas = "Bolas", -- Workspace.Bolas
	PiezaTee = "Tee", -- dentro de cada hoyo: Part donde salen las bolas
	PiezaCopa = "Copa", -- dentro de cada hoyo: Part que detecta la bola (invisible, dentro del agujero)

	-- Atributos en piezas del campo
	AtributoAgua = "Agua", -- true: la bola vuelve al último lugar seguro
	AtributoDueno = "Dueno", -- UserId del dueño de la bola
}

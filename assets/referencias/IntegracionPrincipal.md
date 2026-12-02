# Hoyo Loco: revisión del juego principal

## Probar todo junto en Studio

Desde la rama `arte`, en la raíz del repo, con Git y Rojo 7.4.4:

```powershell
.\assets\referencias\CompilarPrincipal.ps1
```

La receta compila con Rojo y crea `HoyoLoco_Principal_Integrado.rbxlx`. No sobrescribe una copia anterior; para otra compilación se puede pasar `-Salida HoyoLoco_Principal_Revision2.rbxlx`. Admite `-Rojo` y `-CompiladorLuau` con rutas al ejecutable. Si Windows restringe la ejecución de scripts, usa la copia ya generada o ejecuta la receta según la política de tu equipo. La receta no modifica `src/` ni `default.project.json`, no sustituye un lugar publicado y deja el archivo fuera de Git.

Abre la copia en Studio y pulsa **F5**:

1. Cerca de la bola, mantén clic y mueve el cursor: la flecha y la trayectoria siguen el puntero y el palo sube con la barra. Suelta para comprobar el swing y el impacto.
2. Espera a que termine el lobby. La ronda recorre Isla Caramelo, Cañón Rebote y Jardín Luna. Revisa los cambios de luz, las rutas secas y los atajos de rampa y puente.
3. Si una caja entrega el Imán, pulsa **Q** y comprueba los rayos azules. Con dos jugadores, comprueba que la bola atraviese a los avatares, pero conserve sus contactos con el campo y los muñecos de entrenamiento.

## Integración para Jestav

- **Campos:** los tres modelos Rojo quedan en `ReplicatedStorage.Assets.campo`. En el lugar compartido, montar los tres en `Workspace.Hoyos` antes de que arranque la partida, sin reemplazar el lobby. Conservan `Orden` 1–3, `Tee`, `Copa`, `Agua` y `Sand`. La receta local ya los monta.
- **Cursor y carga:** en el controlador existente, usar `Assets.ui.PunteriaCursor` para flecha, trayectoria y tiro. Actualizar el atributo local `CargaGolfVisual` del personaje con la potencia mientras carga y limpiarlo al soltar o cancelar. No agregar otro control de entrada.
- **Impacto:** emitir `GolfImpactoVisual` al aceptar el tiro con `userId`, centro inicial, dirección horizontal y radio. El evento confirma el impulso que ya aplica el servidor; no pide otro tiro. Sin esa conexión, el montaje recurre a detectar el cambio de velocidad.
- **Colisiones:** separar las bolas y los avatares en dos grupos que no colisionen entre sí, y descartar el contacto con avatares de jugadores antes de la reacción de ragdoll. Conservar copa, agua, obstáculos y muñecos de entrenamiento.

El build normal del repo sigue usando el controlador y la física de `src/`. La receta es una prueba de integración, no sustituye la revisión de esos cambios en `logica` ni la publicación del lugar en Roblox.

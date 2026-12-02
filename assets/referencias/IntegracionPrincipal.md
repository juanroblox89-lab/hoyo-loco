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
3. Recoge una caja `?` durante un hoyo. La tarjeta explica la utilidad y muestra el control actual: **Q**, **B** en mando o toque. Comprueba los rayos azules del Imán hacia la copa y la nube violeta de Humo delante del personaje.
4. Con dos jugadores, usa Ráfaga cerca de la bola rival: la onda verde muestra el alcance del empuje de bolas (el alcance para tumbar avatares es menor). Usa Congelar para ver cristales sobre la bola rival inmovilizada. Comprueba que la bola siga atravesando avatares al tirar, pero conserve sus contactos con el campo y los muñecos de entrenamiento. Las cajas reparten habilidades al azar; Congelar no tiene objetivo en solitario.

## Integración para Jestav

- **Campos:** los tres modelos Rojo quedan en `ReplicatedStorage.Assets.campo`. En el lugar compartido, montar los tres en `Workspace.Hoyos` antes de que arranque la partida, sin reemplazar el lobby. Conservan `Orden` 1–3, `Tee`, `Copa`, `Agua` y `Sand`. La receta local ya los monta.
- **Paisaje vivo:** montar los cinco modelos `Vista_*` de `Assets.campo` en `Workspace.PaisajeVivo`, como carpeta hermana de `Hoyos`. Conservan las coordenadas del lobby y de cada mapa. `Vista_Vecindarios` añade ocho edificios con porches, jardines y terrazas; todo es decorativo, sin colisión. Esta separación evita ampliar el área que el servidor usa para colocar cajas. `Assets.efectos.PaisajeVivo` anima barcas, molino, faroles, luna y luciérnagas en el cliente, cerca de la cámara. La receta monta los cinco decorados y guarda un encuadre inicial de Isla Caramelo en la copia local.
- **Cursor y carga:** en el controlador existente, usar `Assets.ui.PunteriaCursor` para flecha, trayectoria y tiro. Actualizar el atributo local `CargaGolfVisual` del personaje con la potencia mientras carga y limpiarlo al soltar o cancelar. No agregar otro control de entrada.
- **Impacto:** emitir `GolfImpactoVisual` al aceptar el tiro con `userId`, centro inicial, dirección horizontal y radio. El evento confirma el impulso que ya aplica el servidor; no pide otro tiro. Sin esa conexión, el montaje recurre a detectar el cambio de velocidad.
- **Colisiones:** separar las bolas y los avatares en dos grupos que no colisionen entre sí, y descartar el contacto con avatares de jugadores antes de la reacción de ragdoll. Conservar copa, agua, obstáculos y muñecos de entrenamiento.

El build normal del repo sigue usando el controlador y la física de `src/`. La receta es una prueba de integración, no sustituye la revisión de esos cambios en `logica` ni la publicación del lugar en Roblox.

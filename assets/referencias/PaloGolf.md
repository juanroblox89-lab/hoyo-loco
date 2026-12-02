# Palo de golf y swing v2

El palo de vinilo coral y crema se compone de primitivas de Roblox: no necesita importar texturas ni subir un mesh. `Handle` es el agarre de mano derecha; el pivote del modelo queda en la base de la cabeza. Las piezas no tienen colisión, consulta ni eventos de contacto.

## Prueba en Studio

Desde la raíz de `hoyo-loco`, rama `arte`:

```powershell
rojo build assets/referencias/PruebaSwingGolf.project.json -o PruebaSwingGolf.rbxl
```

Abre `PruebaSwingGolf.rbxl`, pulsa **F5** y luego **Tirar**. Busca la secuencia de carga, golpe y remate. La bola de la demo se mueve al llegar a la marca de impacto (0,58 s) y luego vuelve a la posición inicial. La demo no usa la física de la partida y su `.rbxl` no se sube al repo.

## Pose al cargar la barra

Abre `HoyoLoco_IslaCaramelo_Carga.rbxlx`, pulsa **F5** y mantén el control de tiro cerca de la bola. El palo sigue la potencia con las dos manos; al soltar, la pose enlaza con el swing cuando se detecta la salida de la bola. Si el tiro no sale, vuelve a reposo. No cambia la potencia ni el lanzamiento.

En la copia local, el controlador de tiro actualiza el atributo local `CargaGolfVisual` del personaje con la potencia de 0 a 1 mientras la barra está activa, la bola sigue lista y el jugador no está tumbado. Lo limpia con `nil` al soltar o cancelar. `PaloGolfVisual` escucha el atributo solo en el personaje local. Para llevarlo al lugar compartido, falta que Jestav conecte esta misma señal desde el controlador en `logica`; no agregar un segundo control ni un remoto.

## Montaje visual en Hoyo Loco

El proyecto principal monta `PaloGolf`, `SwingGolf` y `PaloGolfVisual` en `ReplicatedStorage.Assets.props`. El script visual se ejecuta en cada cliente y equipa el palo en la mano derecha de los avatares. En Studio, pulsa **F5**: el palo no está en Workspace en modo edición, porque se monta al aparecer el personaje. Hay canales para R6 y R15 estándar.

El swing gira el torso, sube el palo, acelera al bajar y desacelera en el remate. La derecha mantiene el mango y la izquierda sigue su parte superior durante el golpe. En R15 el hombro y el codo guían la segunda mano; en R6 el alcance es aproximado porque el brazo es una sola pieza. Cuando la cara del palo alcanza el borde de la bola, salen un destello, chispas y un aro. Si queda fuera del alcance, no sale el efecto. No es un choque físico: el palo no modifica la bola.

## Palo detallado e impacto de tiro aceptado

El palo conserva el agarre y la cara de impacto, con anillos de goma, varilla metálica, suela oscura, línea de mira y estrías en la cara. El efecto añade líneas de velocidad, destello, chispas y un aro breve; sus piezas no tienen colisión.

Abre `HoyoLoco_IslaCaramelo_Golpe.rbxlx`, pulsa **F5**, acércate a la bola y tira. Esta copia emite `GolfImpactoVisual` desde el servidor al aceptar el tiro, con el ID del jugador, centro inicial, dirección horizontal y radio de la bola. El cliente muestra el efecto junto a la bola y reproduce el swing. No cambia el impulso ni espera a que el palo toque físicamente la bola.

En el proyecto compartido falta integrar la señal con Jestav. En su ausencia se conserva la detección aproximada por velocidad, que puede reaccionar tarde, omitir tiros o confundir otra fuente de impulso. La demo conserva su contacto visual sincronizado con el lanzamiento. Revisar el agarre y el efecto en R6 y R15 antes de publicar.

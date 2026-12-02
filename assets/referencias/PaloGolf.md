# Palo de golf y swing v2

El palo de vinilo coral y crema se compone de primitivas de Roblox: no necesita importar texturas ni subir un mesh. `Handle` es el agarre de mano derecha; el pivote del modelo queda en la base de la cabeza. Las piezas no tienen colisión, consulta ni eventos de contacto.

## Prueba en Studio

Desde la raíz de `hoyo-loco`, rama `arte`:

```powershell
rojo build assets/referencias/PruebaSwingGolf.project.json -o PruebaSwingGolf.rbxl
```

Abre `PruebaSwingGolf.rbxl`, pulsa **F5** y luego **Tirar**. Busca la secuencia de carga, golpe y remate. La bola de la demo se mueve al llegar a la marca de impacto (0,58 s) y luego vuelve a la posición inicial. La demo no usa la física de la partida y su `.rbxl` no se sube al repo.

## Montaje visual en Hoyo Loco

El proyecto principal monta `PaloGolf`, `SwingGolf` y `PaloGolfVisual` en `ReplicatedStorage.Assets.props`. El script visual se ejecuta en cada cliente y equipa el palo en la mano derecha de los avatares. En Studio, pulsa **F5**: el palo no está en Workspace en modo edición, porque se monta al aparecer el personaje. Hay canales para R6 y R15 estándar.

El swing gira el torso, sube el palo, acelera al bajar y desacelera en el remate. La derecha mantiene el mango y la izquierda sigue su parte superior durante el golpe. En R15 el hombro y el codo guían la segunda mano; en R6 el alcance es aproximado porque el brazo es una sola pieza. Cuando la cara del palo alcanza el borde de la bola, salen un destello, chispas y un aro. Si queda fuera del alcance, no sale el efecto. No es un choque físico: el palo no modifica la bola.

En la demo el lanzamiento se sincroniza con ese contacto visual. En la partida, el swing provisional detecta un salto de velocidad desde reposo cerca del dueño y apunta a la última posición quieta. Puede llegar tarde, omitir un tiro o confundir otra fuente de impulso. Para sincronizarlo con el juego real, acordar con Jestav una señal de tiro aceptado y el tiempo del impulso. Revisar el agarre y el efecto en R6 y R15 antes de publicar.

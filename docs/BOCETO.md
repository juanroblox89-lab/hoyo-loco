# Boceto del juego y lista de assets para Camilo (v0, 29 nov 2026)

Nombre de trabajo: **Hoyo Loco** (provisional). Juego original de Roblox: golf de fiesta caótico donde todos tiran al mismo tiempo y se sabotean. Inspiración de mecánica: golf simultáneo tipo party game. **No copiamos nombre, personajes ni arte de ningún juego existente**: todo el estilo es nuestro.

**Estudio:** Yashiv Studios (Yatashigan + Jestav). El juego y el grupo de Roblox van a su nombre.

## 1. El juego en 30 segundos
- 2 a 8 jugadores por servidor. Ronda de 3–4 hoyos cortos (60–90 s cada uno).
- Todos salen a la vez desde el tee. Cada quien tira su bola, corre (o va en carrito) hasta ella y vuelve a tirar.
- Gana el hoyo quien la mete primero; puntos por orden de llegada (1.º 10, 2.º 7, 3.º 5…). Al terminar la ronda, podio.
- Caos: puedes empujar a otros jugadores, y en el campo aparecen cajas con objetos de sabotaje.

## 2. Estilo visual (propuesta para que Camilo decida)
- **Juguete de plastilina/vinilo:** formas redondas y gordas, bordes suaves, colores saturados pero no neón, sombras suaves. Pocos detalles finos (se lee bien en celular).
- Paleta base: verde césped cálido, arena crema, agua turquesa, acentos coral y amarillo. Cada jugador tiene un color de bola.
- Personajes: los avatares de Roblox de cada jugador (no hacemos personaje propio en la v1). Camilo hace **accesorios**: gorra de golf, guante, y un palo de golf en la mano.

## 3. Mecánicas que afectan al arte
- **Tiro:** apuntas con la cámara, mantienes para cargar la barra de potencia, sueltas. Se ve una flecha o arco punteado de trayectoria.
- **Terreno:** césped (normal), arena (frena mucho), agua (te devuelve al último lugar seguro), rampas, paredes rebotadoras, zonas de viento.
- **Carrito:** vehículo de 2 plazas para moverse rápido; si chocas a alguien lo empujas.
- **Objetos (cajas en el campo, 4 en la v1):**
  1. **Imán:** atrae tu bola hacia el hoyo unos segundos.
  2. **Bomba de humo:** nube que tapa la vista de los que están cerca.
  3. **Ráfaga:** empuja las bolas de los rivales cercanos.
  4. **Congelar:** la bola del rival más cercano queda en un bloque de hielo 3 s.

## 4. Assets principales (prioridad en orden)
| # | Asset | Notas |
|---|---|---|
| 1 | Bola de golf | Esfera simple; versión por color de jugador (o un solo mesh y color por código). |
| 2 | Hoyo + bandera | Copa hundida, bandera animable (tela que ondea), aro de luz al meter. |
| 3 | Palo de golf | Accesorio en la mano derecha. |
| 4 | Kit modular de campo | Piezas que encajan en una grilla de 8×8 studs: recta, curva, rampa, escalón, borde/baranda, tee de salida, green. |
| 5 | Obstáculos | Molino/hélice giratoria, pared rebotadora, tubo, puente, rocas, árboles redondos, arbustos. |
| 6 | Superficies | Materiales o texturas: césped, arena, agua, madera. |
| 7 | Carrito de golf | 2 plazas, ruedas separadas (para girarlas por código), asiento con punto de anclaje. |
| 8 | Caja de objeto + 4 íconos | Caja con signo "?" que gira; íconos 2D de imán, humo, ráfaga y hielo. |
| 9 | Efectos | Humo, chispas al golpear, salpicadura de agua, hielo, confeti de victoria. |
| 10 | Interfaz | Barra de potencia, minimapa simple, marcador, podio, botón de tiro para celular. |

Primero una **versión gris (greybox)** de un hoyo con las piezas 4 y 5 para probar el juego; luego el arte final pieza por pieza.

## 5. Reglas técnicas de Roblox (para que todo encaje)
- Escala: el personaje mide ~5 studs; 1 stud ≈ 28 cm. Pieza de campo = 8×8 studs de base.
- Mesh: menos de 10 mil triángulos por pieza (máximo 20 mil por MeshPart); colisión simple (caja o "Hull") para piezas de campo.
- Texturas: máximo 1024×1024; usar SurfaceAppearance (PBR) solo donde se note; el resto color + material.
- Pivote en la base y centrado; frente mirando a -Z en Studio; nombres en español sin espacios (`Campo_Recta_8`, `Obst_Molino`).
- Partes que se mueven (aspas, ruedas, bandera) como piezas separadas dentro del modelo, con nombre claro.

## 6. Cómo trabajamos juntos
- **Un solo lugar de Roblox** con **Team Create**, por ahora en un juego normal (el grupo Yashiv Studios se crea después). Camilo entra como editor desde su Studio.
- Camilo modela en **Blender**: personajes, carrito, obstáculos y props. Exporta **FBX** y lo importa con el importador 3D de Studio. El terreno y la distribución de los hoyos se arman en Studio.
- Cada asset terminado va como **Package** dentro de `ReplicatedStorage/Assets/<categoría>`. Si se corrige el Package, se actualiza en todos los hoyos.
- La programación (física de la bola, partidas, puntos, objetos, servidor) la hace Jestav en la rama `logica`. Lee los assets por nombre, así que **no renombrar sin avisar**.
- Lo que esté en progreso va en `ServerStorage/WIP_Camilo`. Avisar en el chat cuando algo pase a `Assets`.

## 7. Lo que necesitamos primero de Camilo
1. Elegir y confirmar el estilo (sección 2). Una imagen de referencia o boceto rápido de 1 hoyo.
2. Kit gris del campo (#4 y #5) para la primera prueba de juego.
3. Bola, hoyo + bandera y palo (#1–#3).

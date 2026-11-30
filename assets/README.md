# Arte: reglas para que encaje con el código

- **Escala:** el personaje mide ~5 studs (1 stud ≈ 28 cm). Pieza de campo = base de 8×8 studs.
- **Mallas:** menos de 10 mil triángulos por pieza (máximo 20 mil por MeshPart). Colisión simple (Box o Hull) en piezas de campo.
- **Texturas:** máximo 1024×1024. SurfaceAppearance solo donde se note; lo demás, color + material.
- **Pivote** en la base y centrado. Frente mirando a -Z en Studio.
- **Nombres** en español, sin espacios ni tildes: `Campo_Recta_8`, `Obst_Molino`, `Bola`, `Bandera`.
- **Partes que se mueven** (aspas, ruedas, bandera) como piezas separadas dentro del modelo, con nombre claro.

## Carpetas
| Carpeta | Qué va |
|---|---|
| `modelos/<categoria>/` | `.rbxm` exportados desde Studio, listos para el juego (`campo`, `obstaculos`, `props`, `vehiculos`, `efectos`, `ui`) |
| `fbx/` | Exportaciones de Blender |
| `blend/` | Fuentes de Blender (si pesan menos de 50 MB) |
| `texturas/` | PNG de texturas e íconos |
| `referencias/` | Bocetos, capturas de estilo |

## Contrato con la lógica (no cambiar sin avisar)
Un **hoyo** es un `Model` dentro de `Workspace.Hoyos` con:
- atributo `Orden` (número: 1, 2, 3…),
- una `Part` llamada `Tee` (donde salen las bolas; mirando hacia +X del hoyo),
- una `Part` llamada `Copa` invisible y sin colisión dentro del agujero (la que detecta la bola),
- piezas de agua con el atributo `Agua = true`,
- piso de arena con material `Sand`.

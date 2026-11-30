# Flujo de trabajo con ramas

| Rama | Quién | Qué va |
|---|---|---|
| `main` | Nadie directo | Lo que ya funciona junto. Solo entra por Pull Request. |
| `logica` | Jestav | Código Luau (`src/`). |
| `arte` | Yatashigan | Modelos, texturas y fuentes (`assets/`). |

## Reglas
1. Cada quien trabaja en su rama y hace commits chicos con mensaje claro (`arte: bola y bandera v1`).
2. Para juntar con `main`, abrir un Pull Request desde tu rama. El otro lo revisa y lo une.
3. Antes de empezar el día: `git pull origin main` en tu rama para traer lo del otro.
4. `arte` no toca `src/`; `logica` no toca `assets/` (salvo para leer nombres).
5. Los nombres de modelos y piezas son contrato: si hay que cambiar uno, se avisa en el PR y se actualiza `src/shared/Nombres.luau`.
6. Archivos de más de 50 MB no se suben (GitHub los rechaza a partir de 100 MB). Para `.blend` grandes, subir solo el FBX y guardar el `.blend` aparte.
7. Nada de claves, cookies ni datos personales en el repo: es público.

## Cómo llega el arte al juego
1. Modelar en Blender → exportar FBX a `assets/fbx/`.
2. Importar en Studio (Importador 3D), armar el modelo con sus piezas y nombres (ver `assets/README.md`).
3. Clic derecho al modelo → **Save to File…** → `.rbxm` en `assets/modelos/<categoria>/`.
4. Commit y push a `arte`, y PR a `main`. Rojo lo carga en `ReplicatedStorage/Assets`.

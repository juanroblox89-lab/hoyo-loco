# Hoyo Loco · Yashiv Studios

Juego original de Roblox: golf de fiesta donde todos tiran a la vez y se sabotean.
Estudio: **Yashiv Studios** (Yatashigan + Jestav). Nombre del juego provisional.

- Diseño, estilo y lista de assets: [docs/BOCETO.md](docs/BOCETO.md)
- Cómo trabajamos con ramas: [docs/FLUJO.md](docs/FLUJO.md)
- Reglas para el arte (medidas, nombres, exportar): [assets/README.md](assets/README.md)

## Estructura

```
src/shared   -> ReplicatedStorage/Compartido   (Config, Nombres)
src/server   -> ServerScriptService/Servidor   (partida, bolas, hoyos grises)
src/client   -> StarterPlayerScripts/Cliente   (tiro, interfaz provisional)
assets/modelos -> ReplicatedStorage/Assets     (.rbxm listos para el juego)
assets/fbx, assets/blend, assets/texturas, assets/referencias  (fuentes del arte)
```

El mapeo está en `default.project.json` (formato [Rojo](https://rojo.space)).
Con Rojo instalado (`rokit install`): `rojo serve` para sincronizar con Studio o
`rojo build -o HoyoLoco.rbxl` para armar el lugar completo.

## Estado

- [x] Partida: espera, 3 hoyos, puntos por orden de llegada, podio
- [x] Bola: tiro validado en el servidor, freno en césped y arena, agua y caída devuelven al último lugar seguro
- [x] Control: mantener para cargar, soltar para tirar (mouse, toque y mando), flecha de dirección y trayectoria punteada mientras cargas; Shift para correr
- [x] 3 hoyos grises de prueba (se crean solos si `Workspace.Hoyos` está vacío)
- [x] Físicas de muñeco de trapo (ragdoll): la bola rápida tumba, E empuja, R te tiras, caída fuerte te tumba; funciona con avatar clásico y con articulaciones nuevas
- [x] Lobby con sala de entrenamiento: 3 muñecos con física (empujar, tirarles la bola), hoyo de práctica con bola propia mientras se espera la ronda (25 s); al terminar el podio vuelves al lobby
- [ ] Carrito
- [x] Cajas de objetos: 4 por hoyo, giran; al tocarlas recibes Imán (guía tu bola a la copa), Humo (nube que tapa), Ráfaga (empuja bolas y tumba a los cercanos) o Congelar (la bola rival más cercana queda en hielo 3 s). Q o botón para usar
- [ ] Arte final (rama `arte`)

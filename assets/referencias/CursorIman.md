# Apuntado al cursor y rayos del imán

## Imán

`Assets.efectos.RayosIman` se ejecuta en el cliente al recibir `fase = "Objeto", objeto = "Iman"` por `RemotoEstado`. La descarga azul parte de la bola y apunta hacia la copa del hoyo activo; dura como máximo `Config.ImanDuracion` y desaparece si se quita o inmoviliza la bola. No se modifica la habilidad ni su física. Si el aviso no incluye `userId`, se usa el nombre visible únicamente cuando corresponde a un solo jugador. Si se cambia el aviso, es preferible incluir el `userId`.

## Cursor: conexión pendiente en `logica`

`Assets.ui.PunteriaCursor.Direccion(bola, camara, excluir)` devuelve una dirección horizontal normalizada. El módulo usa el cursor en teclado y ratón con puntero libre y conserva la cámara en móvil, mando y cámara bloqueada. Si el rayo no encuentra terreno, se proyecta sobre el plano de la bola cuando sea posible.

En el controlador de tiro, construir la lista de exclusión con la carpeta `Bolas` y el personaje local. Usar la misma dirección calculada para la flecha y la trayectoria durante cada cuadro. Al soltar, recalcularla con el cursor actual y pasarla al `FireServer` existente. No agregar otro listener de clic ni otro remoto. Mientras no se conecte el módulo en `src/`, la compilación normal del repo seguirá apuntando con la cámara. La compilación de prueba local incorpora esa conexión en el lugar generado, sin modificar el repo.

## Prueba manual

1. Abrir la copia local `HoyoLoco_CursorIman.rbxlx` y pulsar F5. Cerca de la bola, mover el ratón sin mover la cámara: la flecha y la trayectoria deben seguir el cursor. Soltar y comprobar que la bola sale en esa dirección.
2. En una ronda, recoger y usar el Imán: debe aparecer un zigzag azul brillante con chispas que acompaña la bola hacia la copa. Verificar que el efecto se limpie al acabar la habilidad o al cambiar de hoyo.
3. Verificar que mando y móvil sigan apuntando por la cámara y que no haya mensajes nuevos de error en la salida de Studio.

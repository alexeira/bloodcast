# Cambios

## 0.9.2-alpha

- **Los modelos de voz tienen su sitio.** En los ajustes, en Modelos, los descargas, los cambias, los quitas y eliges el idioma, sin tener una grabación abierta.
- **Cambia de modelo cuando quieras.** Los subtítulos dicen cuál los escribe, con Cambiar al lado. Lo que ya está escrito se queda hasta que lo vuelvas a crear.
- **Quitar el que está en uso no rompe nada.** Otro que tengas en tu equipo ocupa su lugar, si lo hay.
- **Tu agente usa tu modelo.** Si no le dices otra cosa, crea los subtítulos con el que elegiste.

## 0.9.1-alpha

- **Bloodcast en español.** Usa el idioma de tu sistema, o elige English o Español en los ajustes, en General.
- **Volumen para un solo trozo.** Divide el video, haz clic en las ondas de una pista y ajusta o silencia ese trozo, sin tocar el resto.
- **Ajustes que no se pierden.** Si su archivo está dañado, Bloodcast te avisa y lo guarda aparte, en vez de empezar de cero en silencio.
- **Exportaciones completas o ninguna.** Un video que se corta a medias ya no deja medio archivo ni reemplaza el que tenías.
- **Grabaciones que sobreviven al cierre de sesión en Linux.** Al cerrar la sesión, la grabación termina bien y se conserva.
- **Más claro con las ventanas en Linux.** Si tu escritorio no da ninguna para grabar, Bloodcast te dice por qué en vez de mostrar una lista vacía.

## 0.9.0-alpha

- **Bloodcast en Linux.** Graba, edita y exporta en un PC de 64 bits con Wayland, con zooms, zonas tapadas, marcas, subtítulos a partir de tu voz, GIF y tu agente. Probado en GNOME, KDE Plasma, niri, sway y Hyprland.
- **Una línea para instalarlo, o un paquete.** La misma línea que en Mac lo instala solo para ti y comprueba su firma, y se actualiza por su cuenta. Hay un `.deb` para Debian y Ubuntu.
- **Capturas de pantalla también en Linux.** De una pantalla, una ventana o un área, con tu fondo, y copiadas al momento. Para copiar hace falta `wl-clipboard`.
- **Tu sistema elige qué se graba.** En Linux es su propio diálogo el que pregunta por la pantalla o la ventana, cada vez, y un área se arrastra sobre una imagen de la pantalla. La barra sale en una grabación de la pantalla entera.
- **Clics y atajos con tu permiso.** Linux no deja que las apps lean el ratón ni el teclado. Una regla que instalas tú abre los clics, y otra, apagada salvo que la quieras, los atajos.
- **Atajos desde cualquier app en Linux.** GNOME y KDE pueden darte atajos para detener la grabación y para hacer una captura, si lo permites. En los demás, o si no lo permites, asigna una tecla a `bloodcast stop` y otra a `bloodcast shot`.
- **También en Linux se recupera una grabación que se cortó.** Si la app o el equipo se apagan a mitad de una, la barra te ofrece recuperarla.
- **Avisos mientras grabas.** En Mac, Windows y Linux, Bloodcast avisa si el micrófono está silenciado en el sistema (en Linux, si no llega nada de él), y cuando el disco está casi lleno termina bien la grabación y la conserva.
- **Las zonas tapadas en blanco salen en blanco.** Una zona lisa blanca salía negra desde la 0.8.1.
- **Las capturas se ven como se guardan.** La tarjeta y el editor las muestran nítidas, las pequeñas a su tamaño, y es más fácil tomar las esquinas de un área.

## 0.8.2-alpha

- **Capturas de pantalla.** Elige `SHOT` en la barra y luego una pantalla, una ventana o un área. La imagen recibe tu fondo y se copia al momento, lista para pegar.
- **A tu manera.** Ponle detrás un patrón, un color o una imagen tuya, y ajusta el margen, las esquinas y la sombra. La siguiente empieza con el mismo aspecto.
- **Con su propio atajo.** Shift+Cmd+1 en Mac y Ctrl+Shift+1 en Windows abren la elección de un área encima de lo que estés haciendo, y después de la foto sigues ahí. Con Espacio pasas a una ventana y vuelves. Cambia las teclas en los ajustes, en General.
- **Guarda solo las que quieras.** Las capturas guardadas van a una carpeta `Screenshots` junto a tus grabaciones. Las que no guardas se borran.
- **Capturas más limpias de Bloodcast.** Con «Show Bloodcast in captures» activado, ya no salen el velo ni el marco con los que se elige un área.
- **El sonido, a la vista y por pista.** Cada pista de la línea de tiempo tiene su nombre, y sus ondas crecen y bajan con el volumen. Haz clic en una para abrir sus controles.
- **Encuentra antes una grabación.** La bandeja muestra ocho a la vez, con un buscador por nombre o fecha.

## 0.8.1-alpha

- **Recupera también en Windows una grabación que se cortó.** Si la app se cierra a mitad de una, la barra te ofrece recuperarla la próxima vez que la abras.
- **Las zonas tapadas vuelven a cambiar de tamaño.** Arrastra cualquier esquina o lado sobre la imagen, o los extremos de su barra en la línea de tiempo.
- **Píxeles más finos.** Ahora los cuadros son pequeños, y lo que hay debajo queda igual de oculto que antes.
- **Zonas lisas de tu color.** Empiezan en rojo. Las que ya tenías eran casi negras y también pasan a rojo, hasta que elijas otro color.
- **Las zonas tapadas entran y salen con suavidad.** Aparecen justo antes de su momento y se van justo después, y en medio lo ocultan todo.

## 0.8.0-alpha

- **Recupera una grabación que se cortó.** Si la app se cierra a mitad de una, la barra te ofrece recuperarla, con su imagen, sonido, puntero y clics. De momento, solo en Mac.
- **Todas tus grabaciones en la bandeja.** Recórrelas todas, busca una por nombre o fecha, cámbiale el nombre ahí mismo o envíala a la papelera.
- **Tapa lo que otros no deben ver.** Cubre una parte de la imagen con desenfoque, píxeles o un color liso. Se queda sobre lo que oculta aunque haya zoom o cortes, y no se puede leer ningún texto a través de ella. La grabación original lo conserva.
- **Señala lo importante.** Flechas, recuadros y focos, por un momento o durante toda la grabación.
- **Corta el video por sus palabras.** Selecciona palabras en la transcripción y el video se corta ahí. También busca las muletillas, y no quita nada hasta que tú lo eliges.
- **El sonido a mano.** Ajusta el volumen del equipo y del micrófono, mira sus ondas en la línea de tiempo y quita los silencios con un botón. Si no está segura, no corta nada.
- **Atajos en pantalla.** Apagados hasta que los actives en los ajustes. Solo se guardan los atajos, nunca lo que escribes.
- **Estilos.** Guarda el aspecto de una grabación, úsalo en otra o haz que todas las nuevas empiecen con él.
- **GIF y copiar.** Exporta un GIF, y copia cualquier archivo terminado para pegarlo en un chat.
- **Un mismo aspecto para todos los controles.** Lo que está activo se pone rojo, y los ajustes se abren en una ventana a su medida.
- **Más para tu agente.** Zonas tapadas, marcas, palabras, silencios, atajos, estilos y GIF, con los mismos límites que tú. No puede borrar grabaciones ni estilos.
- **Bloodcast en las capturas.** Su barra y sus menús no salen en tus grabaciones. Activa «Show Bloodcast in captures» en los ajustes si quieres que salgan, o si necesitas una captura de su menú.
- Si una grabación con zonas tapadas se abre en una versión anterior, se ve lo que ocultaban, y se pierden si la cambias ahí.

## 0.7.0-alpha

- **Tu agente puede editar por ti.** Conecta Claude, Codex o cualquiera que hable MCP desde los ajustes, en Agents, y pídeselo: quita los silencios, haz zoom aquí, pon subtítulos, pásalo a vertical, expórtalo. El agente ve fotogramas de lo que va haciendo.
- **Lo ves trabajar.** Con la grabación abierta en el editor, lo que cambia el agente aparece en menos de un segundo, y puedes deshacerlo.
- **Lo mismo desde la terminal y por HTTP.** Cada herramienta es un comando, como `bloodcast render-video` (`bloodcast-cli.exe` en Windows), y `bloodcast serve` abre una API local para los programas de este equipo que tengan su token.
- **Solo graba si tú lo permites.** Un agente no puede grabar tu pantalla salvo que arranques el servidor con `--allow-recording`.
- **Una guía para agentes.** `docs/agents.md`, o `bloodcast guide`, explica cómo conectarse, con recetas y todas las herramientas.
- **La cuenta atrás se puede volver a elegir.** OFF, 3 S, 5 S y 10 S se seleccionan cada uno por separado en los ajustes, y solo se ilumina el que está bajo el puntero.
- **Novedades que te esperan.** What's new enseña las tarjetas de todas las versiones que te saltaste, y no dice nada cuando una versión no tiene.

## 0.6.0-alpha

- **Tus propios fondos.** Elige una imagen de fondo, o los colores de base y de tinta para un patrón o un color liso. Las imágenes se copian dentro de la grabación y se ajustan a cualquier forma sin estirarse.
- **Cinco salpicaduras al hacer clic.** Anillo, onda, pulso, trazos y gotas, cada una con su color. Se ven en movimiento en el panel Pointer, con hasta cuatro clics a la vez.
- **Una sola cantidad para todos los zooms.** Los zooms nuevos usan la cantidad que fijes, al cambiarla cambian todos, y un zoom seleccionado puede tener la suya.
- **Una barra lateral para el editor.** Backdrop, Zoom, Pointer, Camera y Text están en una barra que abre el panel que toca. Los ajustes para exportar están a un botón, y muestran cómo va.
- **Un selector de color en todas partes.** Haz clic en cualquier muestra de color para elegirlo con un cuadro y una barra de tono, o escribe el código. Se cierra con Escape o con un clic fuera.
- **Recorta la imagen.** Arrastra el marco sobre la imagen o escribe sus bordes. El puntero y las salpicaduras que quedan fuera se ocultan, y los zooms siguen apuntando a lo que se ve.
- **Las grabaciones antiguas conservan su edición.** Los zooms, los fondos, los ajustes del puntero y la salpicadura elegida se quedan como estaban; sus clics dibujan las salpicaduras nuevas.
- Si una grabación con imagen o colores de fondo, recorte, salpicadura elegida o una cantidad para todos los zooms se abre y se cambia en una versión anterior, los pierde.
- **Ajustes y actualizaciones en un solo sitio.** El engranaje abre una hoja con General, Recording, Updates y About, con las licencias. Updates busca si hay una versión nueva, la descarga mostrando un progreso que puedes cancelar, y la instala solo cuando sales o reinicias. Nunca se reinicia por su cuenta.
- **Qué hay de nuevo después de actualizar.** Cinco cosas pequeñas para probar y la lista completa de cambios. Sale una vez, en un momento tranquilo del inicio, y puedes volver a verla desde About.

## 0.5.1-alpha

- El editor ya no da un salto cuando llegan los subtítulos: una grabación con sonido les guarda su sitio en la línea de tiempo desde el principio.
- Con el primer texto, la línea de tiempo le hace sitio con suavidad en vez de dar un salto.

## 0.5.0-alpha

- Subtítulos a partir de tu voz, con la palabra que se está diciendo en rojo sangre. Eliges entre tres modelos de voz, se descarga una sola vez y escucha en tu propio equipo: la voz nunca sale de él. Corrige las palabras, elige su aspecto, arrástralas adonde quieras y guárdalas también en `.srt`.
- Velocidad: haz clic en un trozo del video y elige entre 0,25× y 16×. La voz conserva su tono, y el sonido de un trozo está activado hasta que lo quites.
- Arrastra la marca de un corte para moverlo. Lo que se quitó ahí se mueve con ella y dura lo mismo.
- Los controles sobre la línea de tiempo son iconos con más espacio, con reproducir en el medio, y ninguno se mueve al seleccionar algo. Bajo el puntero, cada uno dice qué hace y cuál es su tecla.
- La cámara se mueve como quieras: tranquila, suave, rápida o con entrada y salida graduales. También eliges su velocidad y cuánto se suaviza el puntero.
- Exporta a 30, 60 o 120 fotogramas por segundo. A 120, el video avisa de que no es cámara lenta, porque QuickTime Player y Fotos lo tomarían por eso.
- La vista previa se mueve de forma más regular al reproducir.
- Si una grabación con subtítulos o velocidades se abre y se cambia en una versión anterior, los pierde.

## 0.4.1-alpha

- Exportar en un Mac ya no se detiene a medias, como pasaba a veces cuando la grabación tenía sonido.
- Solo cambia la versión para Mac: la app para Windows sigue en la 0.4.0.

## 0.4.0-alpha

- Cortes: toma las tijeras, haz clic donde empieza y donde termina la parte que no quieres, y Retroceso la quita. La línea de tiempo se cierra sobre el hueco, y un clic en las tijeras que quedan ahí la devuelve. La grabación no se toca nunca.
- Textos: T escribe palabras sobre el video. Arrástralas adonde quieras, elige su aspecto y di cuándo aparecen y cuándo se van. Se quedan quietas mientras la cámara se acerca, o siguen el zoom.
- Deshacer y rehacer para todo lo que cambia el editor, con sus propios botones y Cmd o Ctrl+Z.
- Si una grabación con cortes o textos se abre y se cambia en una versión anterior, los pierde.

## 0.3.1-alpha

- Bloodcast para Windows se actualiza solo: la barra avisa cuando sale una versión, y un clic la instala. La versión 0.3.0 para Windows todavía no puede hacerlo, así que esta se descarga a mano una vez.

## 0.3.0-alpha

- La primera versión para Windows, en `Bloodcast-windows.zip`: graba una pantalla, una ventana o un área con sonido, micrófono y cámara, y tiene el mismo editor y la misma exportación. Es experimental: solo se ha probado en un PC con una tarjeta NVIDIA, no está firmada y no se actualiza sola.
- Graba una cámara junto a la pantalla, la del Mac o la de un iPhone, en su propio archivo. Te ves en un círculo sobre el escritorio que puedes arrastrar de esquina a esquina, y que no sale en la grabación.
- La sangre llena la imagen mientras arranca la cámara. Si no da imagen, te dice por qué y qué puedes hacer.
- La imagen se aparta antes de que el puntero la alcance, y se hace más pequeña mientras hay zoom.
- Un panel CAMERA en el editor: mostrarla u ocultarla, tamaño, redondez, sombra, espejo, tamaño durante los zooms y qué hace cerca del puntero. Arrástrala a cualquier parte de la vista previa. Guárdalo todo como tu ajuste por defecto.
- El panel de los zooms y el puntero ahora se llama ZOOM.
- Mueve la barra de grabación adonde quieras con sus seis puntos. Se queda ahí, y un doble clic en ellos la devuelve a su sitio.
- Los micrófonos y las cámaras se abren junto al menú de ajustes, con su nombre completo. El menú se cierra al hacer clic fuera de la app.
- Una grabación que no puede empezar ya no deja una carpeta vacía.

## 0.2.0-alpha

- Graba el sonido del Mac y un micrófono, cada uno en su pista, y los mezcla en el video.
- Pausa una grabación. El tiempo en pausa no está ni en la imagen ni en el sonido.
- Una barra de grabación nueva: un botón de cerrar fácil de acertar, interruptores para el micrófono y el sonido, y un menú para la carpeta donde se guarda, la cuenta atrás y qué micrófono usar. Lo recuerda todo.
- Enseña las ventanas abiertas como imágenes. Señalar la ventana real sigue funcionando.
- Mientras grabas: pausar, empezar de nuevo y descartar, junto a parar. Las dos últimas preguntan antes.
- Avisa cuando se pidió un micrófono o el sonido y no se pudo grabar.

## 0.1.2-alpha

- Un zoom se mueve en los dos ejes a la vez, sea cual sea la forma de la grabación. Cuando era más estrecha o más ancha que el video, un eje esperaba al otro y la cámara hacía una esquina.

## 0.1.1-alpha

- Avisa sobre una grabación solo cuando la imagen se detuvo de forma visible, y dice cuándo. Los fotogramas sueltos que se pierden, que nadie ve, ya no provocan un aviso, y tampoco una ventana que se queda quieta un momento.
- Se compila desde el código en un Mac que nunca ha tenido los paquetes de Blood.

## 0.1.0-alpha

La primera versión pública.

- Graba una pantalla, una ventana o una parte de la pantalla, que eliges señalándola.
- Convierte las ráfagas de clics en zooms que siguen el puntero, o que se quedan en un encuadre puesto a mano.
- Suaviza y vuelve a dibujar el puntero, con desenfoque de movimiento y una salpicadura en cada clic.
- Te avisa cuando el Mac no dio abasto y una grabación perdió fotogramas.
- Exporta a H.265 o H.264, hasta 4K, en 16:9, 1:1, 9:16 o la forma original.
- Se actualiza sola desde versiones firmadas.
- Se instala desde una terminal o una imagen de disco, y recibe el primer arranque con una gota que se convierte en la barra.

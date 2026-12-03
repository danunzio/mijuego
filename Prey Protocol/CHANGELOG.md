# Changelog

## 2026-12-03

- Corregido el color oscuro del jugador y de los enemigos: `flash.gdshader` multiplicaba la textura dos veces porque en un `canvas_item` el `COLOR` del fragment ya la incluye. Ahora los sprites muestran su color real y el retrato de selección coincide con la partida.
- Nuevo ajuste **DISPARO AUTOMÁTICO** en Ajustes, activado por defecto. Al desactivarlo, el arma apunta al mouse y dispara con click izquierdo; el arsenal oculto usa el mismo apuntado para conservar el DPS.
- En modo manual aparece una mira sobre el cursor y se oculta el puntero del sistema mientras dura el combate. En pausa, tienda, mejoras, derrota y menús el cursor vuelve a verse para operar la interfaz.
- El ajuste se guarda en `user://progress.cfg` y se aplica tanto a partidas nuevas como a la continuación de un checkpoint.
- El apuntado manual es opcional: el disparo automático sigue siendo el comportamiento por defecto.
- El soldado chibi del Vanguardia crece un 20 % (de 72 a 86 px de cuerpo) sin tocar la hurtbox: el cambio es visual y no altera el daño recibido.
- El arma inicial se centra en la cintura del personaje en vez de quedar al costado del pecho.
- El jugador pierde el halo y el anillo celeste de selección; sólo conserva la sombra de contacto.
- La sección `ARENA` del menú deja de ser una tarjeta y abre la arena real en modo vitrina: el personaje con su arma, sin enemigos, sin HUD y sin oleadas. Una pista discreta indica `Esc para volver` y `Esc` regresa al menú.
- El retrato de selección usa el mismo soldado chibi que el combate; antes mostraba el arte del comando reservado y no coincidía con el personaje en partida.
- La arena se reduce a 1448 × 1018 px con una banda exterior de 90 px, documentado también en el README.

## 2026-12-02

- Prueba visual de arma única: sólo el primer nodo se dibuja, montado sobre la cintura. Al apuntar a la izquierda se refleja sobre su eje Y para no quedar boca abajo; el resto del arsenal sigue activo y oculto.
- Vanguardia adopta un rig estable sin armas: torso, hombros, brazos y manos mantienen exactamente la misma pose semi extendida; sólo cambian piernas y expresión. Esto permite montar un arma externa en cada mano sin deslizamientos.
- Vanguardia aumenta su cuerpo de 50 a 72 px internos para conservar detalle y proporción.
- Vanguardia estrena cuerpo original de comando arcade sin arma: tres cuadros de reposo, cuatro de caminata y uno de impacto. Las armas continúan como nodos independientes y el retrato de selección usa el mismo arte.
- La arena incorpora una fachada superior modular con tres puertas numeradas, luces, marcos y paneles adaptados a la paleta de cada bioma. La decoración procedural ya no invade esa franja y el límite físico impide caminar o generar enemigos sobre la fachada.
- El alcance ya no se limita a la búsqueda de objetivos: cada bala recibe el alcance efectivo del arma, incluyendo bonificaciones, y desaparece al recorrer esa distancia.
- Se recalibró la escala de combate contra la referencia: jugador de 82 a 50 px internos y enemigos base de 80 a 52 px. Armas, órbita, sombra, halo y colisiones acompañan el nuevo tamaño.
- La selección de personajes se reorganizó como un catálogo: tarjetas compactas a la izquierda, retrato y descripción al centro, y ficha de atributos/equipamiento a la derecha.
- El progreso registra ahora el nivel máximo y la mejor oleada alcanzada por cada combatiente usando su identificador estable.
- El progreso individual se actualiza al subir de nivel y al completar una oleada, por lo que también queda reflejado al guardar y continuar una partida.
- Los recursos de personajes dejaron de depender del caché de clases del editor, corrigiendo la carga de una ejecución limpia o exportada.

## 2026-12-02 · Arte de referencia en partida

- Se corrigió que la selección de personaje mostrara el arte de Brotato pero el jugador en partida usara el PNG original. `apply_character()` ahora recibe la textura resuelta y la restauración de checkpoint también la pasa.
- El escalado de sprites usa el **área opaca** de la textura, no el lienzo completo. El arte de referencia tiene padding transparente: el soldado se veía a la mitad del tamaño y ahora su cuerpo mide ~82 px, igual que el sprite propio y coherente con el hitbox. Los enemigos de referencia usan el mismo criterio (~80 px).
- `stats_regression` verifica que el jugador use el arte de referencia del espejo interno y que la escala se calcule por el área visible.

## 2026-12-02 · Robo de vida

- Nueva stat **ROBO VIDA** (0–30 %): al acertar un enemigo, probabilidad de recuperar 1 HP. Tiene 0,25 s de cooldown y no cura al golpear árboles.
- Mejora de nivel `SIFÓN` (+3 %); se deja de ofrecer al llegar al 30 %.
- Fila **ROBO VIDA** en el panel de pausa; `StatsText` pasa de 382 a 404 px para las 19 filas.
- `life_steal_chance` se guarda y restaura. `stats_regression` cubre tope, negativos, cura y cooldown; `save_regression` cubre persistencia.
- La simulación automática no prioriza esta mejora (su tabla de prioridades no la conoce), así que el impacto real necesita playtest.

## 2026-12-02 · Regeneración continua

- Nueva stat **REGEN**: +0,5 HP por segundo por la mejora `REGENERACIÓN`. Se acumula por delta, cura HP enteros y nunca supera la vida máxima.
- La regeneración es silenciosa: no emite `healed`, así que no genera un popup por segundo; el HUD se actualiza con `stats_changed`.
- Fila **REGEN** en el panel de estadísticas; `StatsText` pasa de 360 a 382 px para las 18 filas.
- `health_regen` se guarda y restaura; `stats_regression` y `save_regression` cubren acumulación de fracciones, tope de vida y persistencia.
- No se tocaron las stats de melé, elementos ni ingeniería.

## 2026-12-02 · Esquiva y cosecha

- Nueva stat **Esquiva** (0–60 %, negativa = 0): roll en `take_contact_damage()`, 0,18 s de gracia tras esquivar y popup `ESQUIVA`. Cubre contacto y proyectiles enemigos. Mejora de nivel `REFLEJOS` (+8 %, se deja de ofrecer en el tope).
- Nueva stat **Cosecha**: +1 material por oleada por mejora, cobrado en `complete_wave()` antes de abrir la tienda. Entrega oro, no experiencia. Mejora `RECOLECCIÓN`.
- El panel de pausa suma las filas **ESQUIVA** y **COSECHA**; `StatsText` crece de 315 a 360 px para que entren las 17 filas.
- Ambas stats se guardan y restauran con el checkpoint; `stats_regression` y `save_regression` las cubren (tope, negativos, gracia y entrega de materiales).
- El pool de mejoras de nivel pasa de 8 a 10 opciones. La simulación de balance puede cambiar por la mezcla de cartas, no solo por las stats nuevas.
- Balance de la tanda (semilla 1, antes de regeneración y robo de vida): tres victorias; Vanguardia 133/133, Explorador 130/130 y Tirador 168/168. La muestra es chica; sirve como humo, no como conclusión de dificultad.
- En esa tanda quedaron pendientes Life Steal, regeneración por segundo y las stats de melé, rangos elementales o ingeniería.

## 2026-12-02 · Estadísticas de combate

- **Adrenalina** y **Sobrecargador** ahora suman **+10 % aditivo** de velocidad de ataque, como indica su descripción. Antes usaban un factor ×0,9 que equivalía a +11,1 %. Se retiró `scale_fire_interval()`, que ya no tenía usos.
- El panel de pausa muestra **VEL. ATAQUE +X %** junto a CADENCIA, con el total del arma principal (bonificación global + mejoras de esa arma) y su propio tooltip.
- El README documenta la fórmula de velocidad de ataque y el piso de 0,08 s, y corrige la recuperación entre oleadas de 15 % a 22 %, que es el valor real del código.
- `stats_regression` incorpora una matriz de velocidad de ataque: base, +100 %, +200 %, −50 %, el límite negativo (×10) y el piso de 0,08 s, además de los efectos de Adrenalina y Sobrecargador.
- No se implementaron aún la curva de rendimientos decrecientes de Brotato, Dodge, Life Steal ni regeneración por segundo; quedan como decisión de diseño.

## 2026-12-02 · Datos de armas y personajes

- Armas y personajes dejaron de estar duplicados entre `main.gd`, `player.gd` y los `.tres`. `WeaponData` ahora incluye la presentación (estilo, colores, proyectil, dispersión, retroceso y glifo) y `CharacterData` define stats, descripción, retrato y arma inicial.
- Los tres personajes viven en `resources/characters/*.tres`; sus armas iniciales son variantes propias en `resources/weapons/starter_*.tres`, con los valores que ya tenían. Comparten id con su versión de tienda para conservar la fusión.
- Desaparecieron `_configure_weapon_presentation()` y los dos `match` de armas iniciales; comprar, equipar y restaurar usan `WeaponData.apply_to()`.
- `resources/weapons/repeater.tres` pasó a llamarse `smg.tres`, en línea con su id canónico.
- **Corrección:** el arma inicial del Explorador no se fusionaba con la SMG porque guardaba el id de su estilo (`repeater`) en lugar del id del arma (`smg`). Ahora fusiona; los saves viejos migran el id al cargar.
- **Corrección:** el rifle de precisión de tienda usaba la presentación por defecto de pistola porque faltaba su rama. Ahora usa `marksman`, proyectil `heavy`, 760 px/s y radio 6, igual que el inicial.
- El nombre visible de las armas de tier I ya no lleva el sufijo " I"; el tier se sigue mostrando aparte en el HUD y en el anillo del arma.
- `tools/data_regression.gd` valida carga, ids, stats de starters, presentación del rifle y fusión del Explorador.
- Validación: datos, estadísticas, árboles, guardado, pausa y hitboxes en verde. Tres simulaciones con semilla 1 terminaron en victoria: Vanguardia 139/139 (nivel 32, 774 M), Explorador 154/154 (nivel 32, 1068 M) y Tirador 192/192 (nivel 31, 737 M). Las diferencias con la tanda anterior son esperables por las dos correcciones y la varianza de la tienda; sigue haciendo falta la batería de nueve corridas con semillas variadas para concluir sobre dificultad.

## 2026-12-02 · Hitboxes y colisiones

- Se corrigió la desincronización entre el tamaño visible y el hitbox: el auto-escalado de sprites del 29/11 había duplicado el tamaño en pantalla (jugador a 96 px, enemigos a 82 px) sin tocar los radios, que cubrían apenas el 39–44 % del cuerpo. Ahora el jugador usa cuerpo r = 30 y hurtbox r = 34; los enemigos parten de r = 30 y escalan por rol (enjambre 21,6; cargador 33,6; bruto 42; élite 52,5; jefe 72). La cobertura queda entre el 73 % y el 77 %.
- El daño por contacto pasó a un `Area2D` Hurtbox en el jugador: ya no depende de que el enemigo se mueva. Un tirador detenido o un jefe cargando la volea también hieren al superponerse.
- Cada bala crea su propia forma de colisión con el radio de `projectile_radius` (2,4–9 px); antes todas usaban 5 px fijos. Se agregó una guarda para que una bala no impacte dos veces en el mismo fotograma.
- Los árboles usan una forma propia de r = 28 para que los disparos dirigidos a la copa cuenten como impactos.
- La separación de multitud subió de 40 a 56 px para acompañar los cuerpos más grandes.
- Se documentó la regla en el README (`Hitboxes y colisiones`) con la tabla de cobertura y el checklist de validación.
- `tools/hitbox_regression.gd` verifica el contacto a 60/70 px con un enemigo quieto, los radios de jugador, enemigo y árbol, y el radio propio de las balas.
- Validación: regresiones de árboles, estadísticas, guardado, pausa y hitboxes en verde. Tres simulaciones de balance con semilla 1 terminaron en victoria: Vanguardia 160/160, Explorador 132/133 y Tirador 120/120. El DPS efectivo subió al dejar de fallar impactos que visualmente entraban; la muestra es insuficiente para concluir un cambio de dificultad, así que hay que repetir la batería de nueve corridas con semillas variadas antes de tocar valores.

## 2026-12-01 · Feedback de combate

- Se agregó una **viñeta roja de vida baja** (≤ 30 %) que pulsa sólo en los bordes, reutilizando el shader de viñeta con un tinte configurable. El centro queda intacto para no tapar la acción.
- Los **críticos** ahora aparecen más grandes (31 px), con rebote de escala y el signo de exclamación; se distinguen de un golpe normal de un vistazo.
- El **jefe** muestra un anillo violeta de carga, con trazo reforzado, antes de la volea radial; su destello de aviso se redujo para no blanquear la silueta.
- El shader de viñeta acepta un color de tinte; se corrigió un error de compilación introducido al añadirlo.
- `tools/screenshot.gd` incorpora `--lowhp`, `--boss` y `--bosstelegraph` para revisar estos estados.
- Validación de balance: 9 corridas automáticas completadas, con **4 victorias y 5 derrotas**. Vanguardia: victoria en 20, derrotas en 4 y 3. Explorador: derrota en 10 y dos victorias en 20. Tirador: victoria en 20, derrota en 19 y derrota en 3. Las derrotas tempranas llegan con sólo dos armas y poco oro, mientras que las corridas que superan esa etapa suelen llegar al final. No se cambiaron valores todavía: hace falta una muestra mayor o pruebas humanas.

## 2026-12-01 · Árboles, oleadas y jefe

- Los árboles ahora mueren en **8 impactos**, como la referencia, en lugar de usar vida escalada por oleada. Conservan el botín de tres materiales y la probabilidad de caja, y suman sacudida, destello y hojas al recibir cada golpe.
- Las armas priorizan enemigos de combate: sólo apuntan a un árbol si no queda ninguna amenaza dentro del alcance, para no gastar DPS en el botín opcional.
- El cartel de oleada suma una segunda línea con el bioma. Cuando cambia el bioma cada cinco oleadas muestra **NUEVO BIOMA** con un destello del color del terreno; las oleadas de élite usan oro y las del jefe, violeta.
- La oleada 20 presenta a **El Coloso** con cartel propio, barra violeta y entrada animada. El jefe ahora aparece dentro del encuadre y no asomando desde el borde superior.
- El jefe y las oleadas de élite tienen carteles y destellos propios, y el panel de jefe entra con una animación breve.
- `tools/screenshot.gd` permite revisar los carteles con `--intro`, `--biome` y `--elite`.
- Se retiró el sombreado superior que oscurecía el tercio alto de la pantalla y se compactó el HUD: barras de vida y XP más cortas y bajas, cápsula de oleada, billetera y barra de jefe reducidas, y barras de élite de 44 × 4, junto con el cartel de oleada más chico. La viñeta bajó a 0,20 para recuperar superficie visible del personaje.
- Se corrigió el subtítulo de la tienda para que reciba la tipografía y el color del nuevo sistema visual, y las regresiones de estadísticas ahora validan los iconos vectoriales en lugar de los PNG de referencia opcionales.
- `tools/tree_regression.gd` comprueba que un árbol sobreviva siete impactos, caiga al octavo y que el contacto sin daño no quite vida ni active invulnerabilidad, incluso con armadura.
- Los árboles ya no aplican daño, sonido, destello ni invulnerabilidad al contacto: el golpe de 0 daño se filtra antes de llegar al jugador y la armadura dejó de convertir 0 en 1 por el mínimo de daño.

## 2026-12-01 · Siluetas, rarezas y biomas

- El enjambre pasó a ser un insecto volador con alas, antenas y aguijón; el cargador, una mole inclinada con cuernos y patas; el bruto, una estrella ancha con hombreras y cuernos. Ahora los roles se distinguen por silueta además de por color.
- Se agregaron hitos de gran tamaño por bioma: empalizadas, tótems y jaulas rotas en Coto de Caza; barriles, placas y tuberías en Óxido; troncos, hongos y helechos en Vegetación; cristales, rocas nevadas y fisuras en Crio. Se retiraron los árboles decorativos para no confundirlos con los árboles destructibles.
- Los árboles ahora reaccionan al daño con sacudida, destello y hojas que caen, y su estallido de muerte usa el color verde propio. Siguen siendo destruibles y conservan el botín de tres materiales con probabilidad de caja.
- La rareza dejó de depender solo del color: círculo, rombo y estrella aparecen en las cartas de tienda, la leyenda del panel de estadísticas y el aviso de objeto encontrado. El panel de objeto usa el icono vectorial cuando falta el PNG de referencia y muestra la rareza en el título.
- Las ranuras vacías del arsenal son opacas para que los props de la arena no se lean a través de ellas.
- El estallido de muerte de cada enemigo toma su color de sangre, en lugar de usar siempre rojo.
- `tools/screenshot.gd` incorpora `--item` y `--trees` para revisar el panel de botín y los árboles sin jugar la partida completa.

## 2026-12-01 · Revisión visual e interfaz

- Se incorporaron las tipografías OFL **Chakra Petch** (títulos y cifras) y **Barlow** (texto corrido), con un tema global y una jerarquía de tamaños común a HUD, menú y paneles. Los archivos y sus licencias viven en `assets/fonts/`.
- El HUD de combate se rediseñó: barra de vida con marco, brillo y estela de daño; experiencia cian segmentada; oleada y tiempo en una cápsula superior; billetera con contorno; y una tira de seis ranuras que muestra el arsenal con icono y tier durante la partida.
- La arena ganó profundidad: props propios por bioma (chatarra, maleza, cristales y rastros de caza), partículas ambientales, grilla con líneas maestras, anillo interior degradado, banda exterior y corchetes de esquina. La viñeta bajó de 0,42 a 0,28 para no apagar el centro.
- El jugador incorpora halo y anillo de selección cian, y los proyectiles enemigos un contorno oscuro para no perderse sobre pisos marrones.
- La tienda muestra iconos vectoriales de armas y objetos, borde y etiqueta de rareza, precio en placa y estados `FALTAN N M` / `ARSENAL COMPLETO` / `FUSIONA`. Se retiró la línea duplicada de armas al pie.
- Las cartas de subida de nivel usan un icono grande, título centrado y un botón `ELEGIR` integrado a la paleta. El panel se ensanchó y las estadísticas se ocultan durante la elección para concentrar el foco.
- El panel de estadísticas suma DPS del arsenal y un pie con la leyenda de rarezas y la ayuda de interacción. La grilla de armas usa iconos vectoriales con tier.
- El menú principal estrena fondo animado con retícula, anillos, partículas y marcas de esquina, además de versión, mayor contraste y botones jerarquizados. Ajustes reemplaza sliders y toggles por defecto por controles con el tema del juego.
- La selección de personaje se rediseñó con tarjetas, retrato, modificadores y arma inicial; el HUD de combate se oculta hasta empezar.

## 2026-12-01

- La oleada 1 ahora reproduce una estructura de aparición por grupos: 4–5 perseguidores desde el segundo 1 y cada 3 segundos, para alcanzar aproximadamente 28–35 enemigos potenciales en lugar de unas diez apariciones aisladas.
- Se elevó la velocidad del perseguidor de 112 a 168 px/s. Conserva una proporción jugable respecto de los 270–375 px/s de los personajes, pero se acerca al ritmo de persecución observado en la referencia.
- Los valores del grupo inicial, su intervalo y su demora quedaron exportados al Inspector para facilitar el balance.
- Se añadió `WaveDirector`, con guiones temporizados propios para las 20 oleadas. Perseguidores, enjambres, tiradores, cargadores y brutos ahora entran en grupos independientes con cantidades, comienzos e intervalos definidos.
- La progresión enseña roles gradualmente: densidad básica en las primeras oleadas, proyectiles desde la cuarta, cargas desde la cuarta/sexta, brutos desde la octava, composiciones mixtas en el tramo medio y refuerzos controlados durante el jefe.
- La probabilidad de material desciende gradualmente de 100 % en la oleada 1 a 70 % en la 20, compensando la nueva densidad sin alterar la claridad económica del inicio.
- Los grupos aparecen más separados y con 0,08 s de escalonamiento por unidad, evitando columnas de sprites perfectamente superpuestas.
- Se añadieron árboles neutrales cada 10 segundos: tienen vida creciente, entregan tres materiales y pueden dejar cajas según Suerte.
- Las cajas redujeron su atracción de 170 a 70 px y las no recogidas se acreditan automáticamente al terminar la oleada, como en la referencia.
- El arsenal guarda un icono de inventario independiente del sprite de combate; escopeta, lanzadores, cañón, rifle y ametralladora ya no muestran espacios visuales vacíos.
- Las seis ranuras del arsenal priorizan icono y tier; el nombre completo y estadísticas permanecen en el tooltip para evitar que textos largos oculten la imagen.
- El simulador informa por oleada enemigos materializados, bajas, árboles y cajas, y deja de mostrar el intervalo antiguo que ya no gobierna las apariciones.
- Se añadió SEMILLA DE CAMPO y la estadística Árbol: cada punto suma 0,33 apariciones esperadas cada 10 segundos sobre la base de 0,50, conectando los árboles con la progresión y la economía.
- El panel de estadísticas muestra ahora ÁRBOLES y explica su efecto al pasar el cursor, para que la compra tenga una consecuencia visible y verificable.
- La vibración de cámara redujo desplazamiento, rotación, duración y fuerza de impactos para conservar contundencia sin perjudicar la lectura.
- El menú principal ofrece CONTINUAR PARTIDA: al volver al menú se guarda oleada, tiempo, personaje, posición, estadísticas, economía, mejoras pendientes y las seis armas con sus tiers y mejoras.
- Se añadió música procedural original diferenciada para menú y combate, con volumen propio persistente en Ajustes.
- El menú principal incorpora retícula animada, anillos ambientales y mayor profundidad visual sin recursos externos.
- El jugador muestra cuatro segmentos cian discretos que conservan su posición legible dentro de grupos densos.
- Se retiraron los segmentos cian alrededor del jugador: competían visualmente con proyectiles y materiales y no encajaban con la silueta existente.
- Las tandas temporales de 3–5 enemigos ahora distribuyen cada integrante por distintos puntos del perímetro, con 0,12 s de escalonamiento, en vez de crear una única bola de sprites.
- Los enemigos incorporan separación local suave para formar grupos legibles sin perder la persecución ni alterar las embestidas.
- Mejoras y tienda admiten accesos 1–4, `R` para reroll, foco inicial en la primera oferta comprable y confirmación sonora discreta al navegar.
- El panel de Ajustes creció para alojar volumen maestro y musical sin recortes; los bucles procedurales redujeron su coste de generación para acelerar el arranque.

Este archivo registra los cambios importantes de **Prey Protocol**. Los cambios indicados como «Sin publicar» todavía forman parte del prototipo en desarrollo.

## [Sin publicar]

### Cambiado

- Primera oleada con spawn individual para ofrecer una apertura legible; tandas dobles sólo entre la segunda y la cuarta, invulnerabilidad de contacto de 0,78 s y recuperación entre oleadas del 22 %.
- Margen seguro de aparición ampliado a 46 px para que las `X` no se recorten; límites separados para números, sangre e impactos durante configuraciones de seis armas.
- Panel de Estadísticas redistribuido para mostrar las doce filas y las seis ranuras sin recortes.
- Los materiales permanecen donde muere el enemigo: el radio magnético inicial baja de 260 a 70 px y sólo aceleran hacia el jugador al entrar en su radio real de recolección. Conservan una breve caída visual y siguen persistentes hasta recogerlos o embolsarlos al terminar la oleada.

- La pausa reconoce directamente la tecla física `Esc`, incluso cuando `ui_cancel` no está serializada o un control de la interfaz tiene el foco.
- Jugador, armas, enemigos, proyectiles, pickups y efectos de combate usan procesamiento pausable explícito; el menú ya no deja la partida ejecutándose detrás.
- Se añadió una prueba headless de regresión que verifica que el jugador se congele al pausar y vuelva a moverse al reanudar.
- La aparición de enemigos ahora comienza con una apertura más tranquila y acelera progresivamente hacia el final de cada oleada.
- Se limitaron a seis los tiradores y a cinco los cargadores simultáneos para evitar combinaciones injustas; ambos límites son configurables desde el Inspector.
- El precio de las armas escala con los espacios ocupados; armas, objetos y servicios también escalan con la oleada para que la economía conserve decisiones durante toda la partida.
- El daño enemigo usa escalones enteros conservadores: la densidad y los nuevos roles aumentan primero la presión antes de sumar otro punto por impacto.

### Añadido

- Aviso flotante `LEVEL UP!` sobre el personaje al subir de nivel, con rebote, ascenso, desvanecimiento y contador cuando se obtienen varios niveles a la vez.
- El HUD distingue explícitamente **ORO** (saldo gastable obtenido al recoger materiales) de **BOLSA** (materiales no recogidos que duplicarán futuras recolecciones hasta agotarse).
- Feedback de combate reforzado tras comparar el original: vibración de cámara suave por arma e impacto, mayor impulso en críticos y muertes, rotación mínima de cámara y estrella procedural de impacto con el color del enemigo.
- Pausa microscópica en críticos y eliminaciones, más marcada en élites y jefe; muerte animada con squash, giro y desvanecimiento en lugar de desaparición instantánea.
- Descarga procedural de armas con humo, casquillos y ondas expansivas para escopeta/cañón; proyectiles enemigos con pulso y estela direccional.
- Feedback contextual para curación, armadura y materiales dobles de la bolsa, acompañado por pulsos en las barras de vida y oro.
- Cartel animado al comenzar cada oleada y entrada reforzada de `OLEADA COMPLETADA`.
- Opción persistente `VIBRACIÓN DE PANTALLA` en Ajustes, aplicada al sistema de cámara.

- Superficie procedural tipo coto de caza: base clara pintada, manchas acuareladas, piedras, arañazos, restos pequeños y perímetro irregular de múltiples trazos sin cambiar la arena rectangular.
- Sombras de contacto para materiales y cajas, coherentes con las sombras existentes de jugador y enemigos.
- Sistema procedural de sangre: ráfagas breves en impactos, manchas alienígenas persistentes al eliminar enemigos y salpicadura roja al recibir daño el jugador.
- Límites configurables de manchas y efectos activos, reciclaje de las manchas más antiguas y limpieza automática entre oleadas.
- Sangre diferenciada por rol enemigo: violeta, turquesa, rosa, verde, carmesí y púrpura de jefe; las manchas usan capas dedicadas para quedar visibles sobre el suelo y debajo de los combatientes.
- Banco de efectos sintéticos multicapa original con transientes, cuerpo tonal, ruido controlado, barridos de frecuencia y saturación suave para armas, impactos y señales de interfaz.
- Efecto propio para disparos enemigos y voleas del jefe, separado tímbricamente de las armas del jugador.
- Seis objetos nuevos: NÚCLEO DE REGENERACIÓN (+1 HP por oleada), BOTAS DE ASALTO (+12 % velocidad), MUNICIÓN INCENDIARIA (+25 % daño), CHALECO TÁCTICO (+2 armadura y +3 vida), CORAZÓN DE HIERRO (+6 vida y +1 HP por oleada) y MANOS RÁPIDAS (+8 % velocidad de ataque).
- Dos armas nuevas: AMETRALLADORA PESADA (cadencia muy alta, alcance medio) y LANZACAÑONES (daño masivo, cadencia lentísima), con presentación propia de arma y proyectil.
- Nueva bonificación de regeneración por oleada (`wave_regen_bonus`), que se suma a la recuperación del 15 %.
- El Vanguardia usa el nuevo soldado chibi y el rifle de asalto como arma inicial; el arma se dibuja respetando su proporción real y compensando la escala del nodo.
- El personaje mira hacia donde apunta el arma: al ser una sola vista, se refleja horizontalmente según el lado del objetivo.
- Nueva sección `ARENA` en el menú principal: vitrina con el personaje y su arma, sin enemigos ni HUD.
- Corregido: `texture_utils.gd` no declaraba su clase global, lo que impedía compilar tres scripts que la usan.
- La arena crece a 2048 × 1440 y suma una banda de terreno decorativo de 300 px más allá del área jugable, con un muro irregular generado por semilla. La cámara puede asomarse a esa banda; el jugador sigue limitado a la arena.
- Las bajas de las oleadas 1 a 8 entregan dos materiales para compensar la menor densidad del mapa grande.
- Se retiraron tres archivos del mod KANA MultiRes que habían entrado por error y no compilan en este proyecto.
- Las texturas de referencia pasan a estar versionadas: el proyecto ya no pierde el arte al clonarse.
- Las oleadas de élite ya no aparecen cada cuatro: el calendario se sortea al iniciar la partida entre 11 o 12, 14 o 15 y 17 o 18, como en la referencia. Ninguna antes de la oleada 11.
- El spawn de enemigos es por tandas: doble en las oleadas 1 a 7 e individual desde la 8. El arranque vacío era lo que dejaba al jugador sin materiales ni armas.
- Nuevas perillas exportadas `batch_scale` y `enemy_damage_growth_scale`, con overrides `--batch` y `--dmgscale` en el simulador.
- Estadística de **suerte**: corre las probabilidades de rareza de los objetos de tienda y de caja. Con 0 puntos queda el 70/25/5 original; con 50 puntos pasa a 10 % común, 54 % raro y 36 % épico.
- Fuentes de suerte: mejora OLFATO (+10) y objeto TRÉBOL DE CAMPO (+8).
- Oleada de élite cada cuatro: aparece un bruto potenciado (doble vida, +1 daño, 25 % más grande) con aura dorada, barra dorada y caja garantizada al morir. El HUD anuncia la oleada en naranja.
- Ajustes de audio y pantalla desde el menú principal: volumen maestro y pantalla completa, persistidos junto al progreso.
- La escena de arranque aplica el volumen y el modo de pantalla guardados.
- Sistema de tiers de arma (I–IV) y combinación: al comprar un arma que coincide en id y tier con otra que ya tenés, ambas se fusionan en una del tier siguiente. La nueva hereda las mejoras de la anterior y libera un espacio.
- El daño se duplica por tier, de modo que fusionar conserva el daño total y gana un espacio: el tier IV se alcanza combinando, no comprando.
- La tienda sólo vende tier I; con las seis armas ocupadas sólo ofrece armas que puedan fusionarse y la tarjeta lo indica con `FUSIONA`.
- El arma inicial entra en el sistema de combinación con el id de su estilo.
- Nuevo RIFLE DE PRECISIÓN en el catálogo, para que el Tirador pueda combinar su arma inicial.
- El crecimiento de vida enemiga sube de 1,06 a 1,10 para compensar el poder extra de la combinación.
- Los catálogos de armas y objetos pasan de `const Array[Dictionary]` a recursos tipados (`WeaponData`, `ItemData`) guardados en `resources/`. Agregar contenido nuevo es crear un `.tres`, sin tocar `main.gd`.
- Cada arma declara su `tier` en el recurso, listo para la combinación.
- Estadística de **crítico**: probabilidad acumulable (máximo 100%) y multiplicador ×2. Cada disparo hace su propia tirada.
- Estadística de **armadura** con reducción decreciente: 15 puntos equivalen a la mitad del daño recibido y nunca se alcanza la inmunidad.
- Los críticos se muestran en naranja, con signo de exclamación y tamaño mayor que el daño normal.
- Dos mejoras de nivel nuevas —PUNTERÍA FINA y BLINDAJE— y dos objetos de tienda —MIRA DE PRECISIÓN y PLACA DE CERÁMICA—.
- El panel de estadísticas muestra crítico y armadura.
- Menú principal con `JUGAR` y `SALIR`, construido por código y consistente con la paleta del juego.
- Progreso persistente en `user://progress.cfg`: mejor oleada, partidas jugadas y victorias. La partida se registra una sola vez, incluso si se gana y después se pierde en modo sin fin.
- Botón `MENÚ PRINCIPAL` en el panel de pausa.
- La escena de arranque pasa a ser el menú; el juego se inicia desde ahí.
- Barra de vida sobre enemigos de élite —brutos y jefe— con color por porcentaje restante; el rol se marca con `elite` en los datos del enemigo.
- La arena cambia de bioma cada cinco oleadas —Hangar, Óxido, Vegetación y Crio—: piso, grilla, marco y escombros se recolorean y se regeneran con otra semilla, y el nombre del bioma aparece junto a la oleada.
- Iconos vectoriales en el HUD —corazón de vida, estrella de nivel y diamante de materiales— dibujados por código en `scripts/hud_icon.gd`, sin depender de assets externos.
- Piso de arena con manchas de terreno y escombros generados por procedimiento con semilla fija, más un marco con sombra interior en escalones.
- Viñeteado de pantalla mediante shader para concentrar la lectura en el centro.
- Banda de oscurecimiento detrás del HUD superior, para separar interfaz y mundo.
- Sombras de contacto en jugador y enemigos: sin ellas los sprites parecían flotar.
- Orden por profundidad (Y-sort) entre jugador y enemigos, para que una silueta grande no tape al jugador cuando está detrás.
- Contorno oscuro en los números de daño y en todos los textos del HUD.
- `tools/screenshot.gd` para capturas de revisión visual desde la línea de comandos.
- Estelas, núcleo luminoso y resplandor pulsante diferenciados para proyectiles de pistola, repetidora y cañón.
- Saldo e inventario de armas visibles en la tienda.
- Animación procedural del jugador con respiración y balanceo en reposo, rebote y compresión al moverse, transiciones suaves y seguimiento parcial de las armas.

### Mejorado

- El audio utiliza generadores aleatorios independientes para síntesis y variación de tono, por lo que ya no altera las tiradas de jugabilidad.
- Mezcla con 18 voces, reutilización de voces libres, ganancias por categoría y límites anti-saturación para impactos y materiales consecutivos.
- Se retiraron las piernas procedurales superpuestas porque los PNG actuales ya incluyen sus propias extremidades; el movimiento vuelve a depender de la deformación del sprite completo.
- Las ofertas de tienda ahora se renderizan como tarjetas compuestas con icono, encabezado, rareza, descripción adaptable y precio independiente, evitando desbordes bajo el panel lateral.
- El panel de estadísticas usa una tabla compacta de dos columnas con colores funcionales para vida, daño, armas y materiales.
- Tarjetas de tienda con mayor contraste, separación visual, iconos más grandes y estado de selección destacado.
- Barras de vida y experiencia con colores y bordes más legibles durante el combate.
- Biblioteca externa de arte de referencia configurable por ruta absoluta (`reference_root`), con cache en memoria, espejo interno y fallback automático a los sprites originales.
- Efectos sonoros sintéticos originales para armas, impactos, daño, materiales, cajas, niveles, oleadas y compras.
- Contador de cajas recogidas y mejoras pendientes durante el combate.
- Agrupación de impactos consecutivos sobre el mismo enemigo para reducir ruido visual.
- Orientación automática de cada arma hacia su objetivo actual.
- Modo de referencia visual local con carga opcional de un subconjunto de personajes, enemigos, armas e íconos de objetos de Brotato.
- Fallback automático a los sprites originales de Prey Protocol cuando los recursos de referencia no están disponibles.
- Íconos visuales para objetos encontrados y ofertas compatibles de la tienda durante la comparación local.
- Mejoras pendientes vinculadas a cada nivel ganado; se resuelven consecutivamente al terminar la oleada.
- Parámetro `--hpgrowth` en el simulador de balance para barrer el crecimiento de vida enemiga.
- El simulador compra por prioridad (armas, mejoras, objetos) en lugar de por orden de slot; antes podía gastar en objetos y terminar con una sola arma.
- Probabilidades ponderadas para objetos comunes (70 %), raros (25 %) y épicos (5 %).
- Números de daño causado a enemigos, con un límite simultáneo configurable para preservar legibilidad y rendimiento.

### Cambiado

- Las bonificaciones de daño, cadencia y alcance pasan a ser aditivas: personaje, mejoras de nivel, objetos y mejoras de tienda se suman como porcentajes en lugar de multiplicar el intervalo o el daño final. El DPS deja de crecer de forma compuesta y el tiempo hasta matar se mantiene estable entre 0,18 y 0,39 s.
- La mejora de alcance por nivel se aplica a todas las armas y no sólo a la principal.
- La pausa se procesa desde `_input`, independiente del orden de frames, en lugar de consultar la acción en `_process`.
- Arena ampliada a 1920 × 1080 con cámara que sigue al jugador de forma suave, limitada al interior de los límites; las paredes de la escena se ajustan al tamaño configurado.
- Las mejoras de daño pasan de +1 plano a +15 % proporcional, con un piso de +0,25: el daño plano hacía que las armas de alta cadencia escalaran muy por encima de las lentas, y sin piso las armas de daño bajo no progresaban en las primeras oleadas.
- Alcance de atracción de materiales ampliado a 260 px y el de cajas a 170 px, para sostener la economía en la arena más grande.
- La vida enemiga suma un factor multiplicativo por oleada (`enemy_health_growth`, 1,06) para frenar el colapso del tiempo hasta matar en las oleadas tardías; sin él, seis armas mejoradas bajaban el TTK de 0,74 s a 0,03 s.
- La curva de vida enemiga se centraliza en `Game.scaled_enemy_health()` y el simulador la reutiliza en lugar de duplicar la fórmula.
- Las texturas de referencia se identifican por el nombre original del archivo, compartido entre la biblioteca externa y el espejo interno; se eliminó el prefijo `res://` de los datos.
- Reducido el escalado de daño enemigo por oleada; la presión depende más de composición, vida y densidad.
- El simulador de balance resuelve correctamente varias cajas y mejoras pendientes consecutivas.

### Corregido

- El simulador usaba la opción `--seed` de Godot, que **no siembra el RNG global**: dos corridas con la misma semilla daban resultados distintos. Ahora siembra con su propio `--seed` y las comparaciones son reproducibles.
- El coste de arma por espacio ocupado baja de +75 % a +55 %: con el valor anterior, un cañón en la oleada 8 costaba 55 materiales cuando el jugador juntaba 42, y quedaba clavado con tres armas.
- La tienda no ofrece ventas como relleno cuando el jugador ya ocupa las seis armas: sin una oferta de reemplazo en la misma visita, vender era una trampa que sólo quitaba DPS.
- `enemy_health_growth` quedaba en 1,15 por defecto mientras la documentación indicaba 1,06; corregido a 1,06.
- Corregida la configuración del ancho de íconos de tienda para Godot 4.7 (`icon_max_width` como constante de tema).
- Evitadas muertes y recompensas duplicadas cuando varios proyectiles impactan al mismo enemigo en un único frame.

### Añadido anteriormente

- Cinco roles enemigos con desbloqueo y escalado por tipo: perseguidor, enjambre, cargador, tirador y bruto.
- Enjambre en tríos, cargador con embestida telegrafiada, tirador con aviso previo y bruto grande y resistente.
- Retroceso de arma y destello de boca al disparar.
- Pop de escala al recibir daño en jugador y enemigos.
- Jefe de oleada 20 con 320 de vida, barra propia y volea radial de proyectiles.
- Curva de oleadas de 20 s con +5 s por oleada, tope 60 s y oleada final de 90 s.
- Telegrafía visual: anillo pulsante del cargador y destello del tirador antes de atacar.
- Selección de personaje al iniciar cada partida, con tres combatientes de estadísticas y arma inicial propias.
- Vanguardia: más vida y daño, menor velocidad, cadencia y alcance.
- Explorador: más velocidad, cadencia y recolección, con menos vida y alcance.
- Tirador: más daño y alcance, con menos vida, velocidad y cadencia.
- Sprites PNG originales para los tres personajes.
- Los modificadores de daño, cadencia y alcance del personaje se aplican también a las armas compradas.
- Nombre del personaje visible en el panel de estadísticas y en el resumen final.
- Recuperación del 15 % de la vida máxima al comenzar cada oleada.
- Curva de XP configurable (base + crecimiento por nivel).
- Vida, daño y velocidad configurados por rol enemigo.
- Sprites PNG originales para jugador, enemigo y enemigo tirador, con contorno simple.
- Animación por código: inclinación al moverse, estiramiento/aplanado, volteo horizontal y balanceo en enemigos.
- Destello blanco por shader al recibir daño (jugador y enemigos).
- Simulador de balance headless (`tools/balance_sim.gd`).
- Generador reproducible de sprites (`tools/make_sprites.py`).
- Tienda de cuatro ofertas que combina armas, objetos pasivos y servicios.
- Reroll de tienda con coste creciente (2 M por tirada) y reinicio en cada oleada.
- Mejora de armas equipadas: +1 daño o −10% de cadencia.
- Venta de armas por el 50 % de su coste original.
- Rarezas común, rara y épica con color propio en la tienda.
- Objetos pasivos ampliados de tres a ocho, incluido el imán de recolección.
- Bolsa de materiales: lo no recogido al cerrar una oleada se conserva y se suma a los drops de oleadas posteriores.
- Límite de 50 materiales simultáneos en el suelo; el excedente se fusiona con un material existente.
- Flash de impacto y onda de muerte en los enemigos.
- Sacudida de cámara al recibir daño.
- Victoria al completar la oleada 20 (límite configurable desde el Inspector).
- Pantalla de victoria con resumen de partida y opción de continuar en modo sin fin o reiniciar.
- Resumen de nivel, armas y materiales en la pantalla de derrota.
- Representación geométrica de cada arma equipada alrededor del jugador.
- Colores, formas, tamaños y velocidades de proyectil diferentes según el arma.
- Escalado de vida, daño y frecuencia de aparición de enemigos por oleada.
- Duración progresiva de oleadas, desde 20 hasta un máximo de 60 segundos.
- Enemigos tiradores diferenciados que comienzan a aparecer desde la oleada 4.
- Proyectiles enemigos y límite de 100 enemigos simultáneos.
- Números flotantes rojos al recibir daño.
- Cajas poco frecuentes cuyo contenido permanece oculto durante el combate.
- Pantalla de objetos encontrados al finalizar la oleada, antes de las mejoras y la tienda.
- Pausa mediante `Esc`, con resumen de estadísticas y acciones para continuar o reiniciar.
- Panel de estadísticas visible durante la selección de mejoras y la tienda.
- Tienda básica posterior a las mejoras, con compra de armas mediante materiales.
- Pistola auxiliar, repetidora y cañón de mano como primeras armas comprables.
- Límite funcional de seis armas simultáneas.
- Transición de fin de oleada con aviso de **OLEADA COMPLETADA**.
- Selección entre tres mejoras aleatorias de estadísticas al finalizar cada oleada.
- Mejoras disponibles para vida máxima, movimiento, daño, cadencia y alcance.
- Continuidad entre oleadas conservando las estadísticas elegidas.
- Arena 2D de 1280 × 720 con cámara fija y límites físicos.
- Jugador provisional con movimiento mediante flechas y desplazamiento diagonal normalizado.
- Generación progresiva de enemigos con persecución automática.
- Pistola automática que selecciona al enemigo más cercano dentro de su alcance.
- Sistema de proyectiles, daño, eliminación de enemigos y materiales recolectables.
- Progresión básica de experiencia, niveles y aumento automático de vida máxima.
- Daño de contacto con un período breve de invulnerabilidad.
- Oleadas de 20 segundos, transición entre ellas y condición de derrota al llegar a 0 HP.
- Reinicio inmediato mediante `R` o `Enter`.
- HUD de vida, experiencia, nivel, materiales, oleada y tiempo restante.
- Parámetros principales de balance exportados para su edición desde el Inspector.
- Separación modular en escenas para jugador, enemigos, arma, proyectil, material y HUD.

### Cambiado

- La duración inicial de oleada pasa de 30 a 20 s y la oleada 20 dura 90 s.
- La velocidad enemiga deja de escalar por oleada; ahora es fija por rol, como en la referencia.
- Vida y daño escalan por tipo de enemigo en lugar de aplicarse de forma global.
- El panel de estadísticas muestra daño, cadencia y alcance efectivos del arma principal.

### Configuración

- `scenes/main.tscn` establecida como escena principal del proyecto.
- Renderizador Compatibility configurado para favorecer compatibilidad y rendimiento durante el prototipo.
- Ejecutable de Godot 4.7.2 incluido junto al proyecto y excluido del repositorio.
- Proyecto reubicado en la carpeta `Prey Protocol/`.

### Corregido

- Los objetos recogidos ya no interrumpen la partida por un diccionario de solo lectura.
- El jugador atraviesa a los enemigos en lugar de quedar bloqueado por ellos; el daño por contacto se mantiene.
- Los enemigos ya no aparecen sobre el jugador: distancia mínima de aparición configurable.
- `config/features` alineado con el renderizador Compatibility; eliminados el driver Vulkan de Windows y el motor de física 3D heredados.
- Nombre del proyecto corregido a «Prey Protocol».
- La condición de victoria ya puede alcanzarse; antes las oleadas continuaban de forma indefinida.
- Las mejoras y el panel de estadísticas obtienen el arma principal sin depender de una ruta fija, evitando fallos si cambia la composición de armas.

### Documentación

- Documento de diseño y alcance normalizado como `README.md`.
- Incorporada la filosofía visual y de interfaz basada en el enfoque minimalista de Blobfish Games, con el estado de cada pilar en el prototipo.
- Documentada la política de control de versiones: publicar solo con autorización explícita.
- Incorporado este changelog para documentar cambios relevantes en adelante.
### Salpicaduras orgánicas

- Se reemplazaron las acumulaciones de círculos por manchas poligonales irregulares.
- Los impactos ahora combinan un núcleo dentado, chorros direccionales y microgotas dispersas.
- Las manchas persistentes se aplanan sobre el suelo y conservan el color propio de cada enemigo.

### Escala de arena y avisos de aparición

- La arena base pasa de 1920 × 1080 a 1344 × 1024 para aproximar la proporción mapa/cámara observada en Brotato.
- Las apariciones enemigas muestran una X roja durante 0,7 segundos antes de materializarse.
- El tiempo de aviso puede modificarse desde el inspector.

### Pantalla de subida de nivel

- La selección de mejoras ahora presenta cuatro tarjetas con iconos, efecto destacado y acción inferior.
- Se agregó reroll funcional con coste creciente en materiales.
- Se compactó el panel lateral de estadísticas para aproximar la jerarquía visual de la referencia.
- Se añadió una línea inferior con las 20 oleadas, progreso actual, hitos y jefe final.

### SMG y escopeta doble

- La SMG entra en la tienda con alta cadencia, ligera imprecisión, trazadoras finas y sonido propio.
- La escopeta dispara cuatro perdigones en cono y cuenta con fogonazo ancho, retroceso, sacudida y audio contundente.
- Ambas armas conservan la combinación por tiers y ocupan uno de los seis espacios disponibles.

### Pausa global

- Escape abre y cierra la pausa desde combate, selección, fin de oleada, objetos, mejoras, tienda, victoria y derrota.
- Al continuar se restaura exactamente la sección anterior y el mundo solo vuelve a ejecutarse si era combate.

### HUD superior

- Se eliminó la banda de sombreado que cubría toda la parte superior durante el combate.
- Las barras y textos conservan sus fondos y contornos locales para mantener la legibilidad.

### Estadísticas, armas y bolsa

- Cada fila del panel de estadísticas ofrece una explicación contextual al pasar el cursor.
- El panel muestra los seis espacios de armas con nombre, tier, daño, cadencia y alcance.
- Materiales disponibles y materiales guardados en la bolsa usan filas, iconos y ayudas separados.

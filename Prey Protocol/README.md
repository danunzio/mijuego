# Prey Protocol

> Sobreviví a la cacería.

**Estado:** prototipo evolutivo en desarrollo con ampliaciones puntuales autorizadas.  
**Motor:** Godot 4.7.2 · **Lenguaje:** GDScript · **Plataforma inicial:** Windows PC.

Los cambios importantes del proyecto se registran en [CHANGELOG.md](CHANGELOG.md).

## Concepto

Prey Protocol (título provisional) es un videojuego de acción roguelite y supervivencia en arenas 2D, con perspectiva cenital. Combatientes, mercenarios y criminales terrestres son secuestrados por una civilización extraterrestre para servir como presas en distintas arenas de cacería.

La referencia funcional principal es [Brotato y su wiki](https://brotato.wiki.spellsandguns.com/Brotato_Wiki). La variedad y personalidad de los combatientes se inspira en Broforce, y la premisa narrativa en Predators (2010). El juego tendrá identidad, código y recursos originales.

## Principios de diseño

- **Jugabilidad primero:** validar la diversión antes de invertir en gráficos definitivos.
- **Simplicidad:** por defecto durante el combate solo se controla el movimiento. El apuntado con mouse es una opción, no un requisito.
- **Combate automático:** por defecto todas las armas apuntan y atacan automáticamente según su alcance y cadencia; no hay recarga manual. En Ajustes se puede desactivar para apuntar y disparar con el mouse.
- **Arenas simples:** superficies rectangulares más grandes que la pantalla, con cámara que sigue al jugador, sin exploración ni obstáculos complejos. La arena cambia de bioma cada cinco oleadas para marcar el avance de la partida.
- **Progresión y rejugabilidad:** recursos, niveles, armas y mejoras que permitan construir configuraciones diferentes.
- **Respuesta inmediata:** movimiento preciso, impactos legibles, recolección satisfactoria y reinicio rápido.

## Filosofía visual y de interfaz

Referencia de enfoque: el trabajo de Thomas Gervraud (Blobfish Games) en Brotato, Space Gladiators y Lost Potato. La idea central es sacrificar complejidad artística innecesaria para ganar velocidad de producción, claridad visual y variedad de personajes, armas e ítems. Con cientos de enemigos, proyectiles y números en pantalla a la vez, un arte demasiado detallado estorba más de lo que ayuda.

Estos pilares guían las decisiones gráficas y de UI del proyecto.

### 1. Legibilidad instantánea en medio del caos

- **Contornos oscuros gruesos y colores planos** en personajes, enemigos, armas y proyectiles. Sin texturas complejas ni degradados saturados: el ojo debe distinguir en fracciones de segundo qué es una bala enemiga, qué es un material y dónde está el jugador.
- **Fondos sobrios y de bajo contraste** para que los elementos vivos destaquen de inmediato.
- **Siluetas y tamaños coherentes**: los enemigos numerosos son pequeños y rápidos; los grandes o de élite comunican su rol por tamaño y presencia, sin necesidad de texto.

### 2. Reutilización modular y variedad barata

- **Cuerpo y equipamiento separados**: las armas son piezas independientes que se instancian y se orientan solas hacia sus objetivos, en lugar de dibujar cada personaje con cada arma.
- **Variaciones puntuales sobre una base común** (color, accesorio, visor, expresión o postura) para ampliar el catálogo de personajes e ítems sin frenar el desarrollo.

### 3. Feedback visual corto y exagerado

- **Retroceso del arma** al disparar, y arcos o estocadas rápidas en armas cuerpo a cuerpo.
- **Avisos previos a los ataques enemigos**: marca en el suelo, cambio de postura o destello breve para que la reacción sea justa.
- **Números flotantes, destellos de impacto, salpicaduras y partículas simples**: contundencia sin llenar la pantalla de humo visual. Los impactos generan una ráfaga breve y cada enemigo derrotado deja una mancha alienígena hasta finalizar la oleada.

### 4. Interfaz limpia y directa

- **Tipografías de sistema legibles a distancia**: Chakra Petch para títulos y cifras, Barlow para texto corrido (SIL Open Font License).
- **Iconos reconocibles junto a los números** de estadísticas, en lugar de párrafos largos durante las pausas entre oleadas. Las armas y objetos usan iconos vectoriales propios que heredan color y silueta del combate.

### Estado en el prototipo

| Pilar | Implementado | Pendiente |
|---|---|---|
| Contornos y colores planos | Sprites de 128 × 128 con borde oscuro | — |
| Fondos sobrios | Arena de tono medio con escombros, manchas, partículas ambientales e hitos propios por bioma; cuatro biomas que rotan cada cinco oleadas | Más biomas |
| Armas modulares | Armas independientes que apuntan solas, con retroceso y destello | — |
| Variación sobre una base | Tres personajes con rasgos propios y cinco roles enemigos con siluetas diferenciadas (insecto, mole con cuernos, estrella ancha, engranaje y jefe) | Más accesorios y expresiones |
| Feedback | Flash, onda de muerte, números flotantes con contorno, críticos con rebote, viñeta de vida baja, sangre procedural, sacudida, sombras de contacto y avisos de ataque | — |
| Profundidad | Orden por Y entre jugador y enemigos; viñeteado de pantalla | — |
| Interfaz | Tipografías OFL, HUD compacto sin sombreado superior, barra de vida con estela, billetera, arsenal de seis ranuras, iconos vectoriales de armas y objetos y rarezas codificadas por forma | — |

El prototipo incluye además efectos sonoros y dos bucles musicales sintéticos originales —menú y combate— generados en tiempo de ejecución. Son deliberadamente simples y sirven para validar ritmo, legibilidad y respuesta antes de producir audio definitivo. Música y volumen maestro tienen controles separados; la vibración de cámara es deliberadamente corta y moderada, y puede desactivarse desde Ajustes.

Estas referencias son guías de diseño, no autorización para reproducir recursos protegidos.

## Hitboxes y colisiones

> **Regla crítica:** un hitbox mal calibrado rompe la confianza en el combate más que
> cualquier carencia gráfica. Si una bala atraviesa visualmente a un enemigo sin dañarlo,
> o un enemigo se superpone al jugador sin herirlo, el jugador deja de creer en lo que ve.
> Este punto debe validarse en **cada** cambio de arte, escala o balance.

- **El hitbox es una decisión de diseño, no una consecuencia del PNG.** Se define por rol
  y se mantiene estable aunque cambien la textura, el arte de referencia o la escala visual.
- **Cobertura objetivo: 70–85 % del cuerpo visible** (sin contar halos, sombras ni adornos).
  Menos que eso hace que los impactos "no cuenten"; más, que se reciba daño sin contacto.
- **Una sola fuente de escala.** Si un rol crece (`size_scale`), sprite y forma se derivan
  del mismo valor; nunca se ajusta uno sin el otro.
- **El sprite puede deformarse; el hitbox no.** Rebote, squash, inclinación y destellos
  son puramente visuales.
- **Proyectiles:** el radio de colisión sigue a `projectile_radius`. Debe cumplirse
  `radio_bala + radio_enemigo > velocidad / 60` para que no haya túnel a 60 Hz.
- **Daño por contacto:** depende de la superposición real de hurtboxes, no de que el
  enemigo se esté moviendo.
- **Formas simples:** círculo para cuerpos redondeados, cápsula para humanoides,
  rectángulo para estructuras.
- **Validación obligatoria** con *Depurar → Mostrar formas de colisión*: impacto en el
  borde del sprite, contacto al tocarse (no antes ni después), árboles, materiales,
  límites de arena y todos los tamaños (enjambre, bruto, élite y jefe).

| Entidad | Sprite en pantalla | Hitbox | Cobertura |
|---|---:|---:|---:|
| Jugador (cuerpo y proyectiles enemigos) | ~82 px | r = 30 | 73 % |
| Jugador (hurtbox de contacto) | ~82 px | r = 34 | 83 % |
| Perseguidor | ~78 px | r = 30 | 77 % |
| Enjambre | ~56 px | r = 21,6 | 77 % |
| Cargador | ~92 px | r = 33,6 | 73 % |
| Bruto | ~113 px | r = 42 | 74 % |
| Bruto élite | ~141 px | r = 52,5 | 74 % |
| Jefe | ~197 px | r = 72 | 73 % |
| Árbol (tronco y copa baja) | ~80 px | r = 28 | 70 % |
| Bala del jugador | 2,4–9 px | = `projectile_radius` | — |
| Bala enemiga | ~12 px | r = 6 | — |

La cobertura es el diámetro del hitbox dividido por el ancho visible del cuerpo. El cuerpo
físico del jugador (r = 30) también recibe los proyectiles enemigos; el `Area2D` de contacto
(r = 34) existe para que el daño no dependa de que el enemigo se mueva.

Cualquier cambio en estos valores exige volver a probar legibilidad, justicia y balance:
agrandar hitboxes sube el DPS efectivo y también el daño recibido, así que hay que correr
`tools/balance_sim.gd` antes de darlo por cerrado.

## Controles

| Acción | Control |
|---|---|
| Movimiento | Flechas ↑ ↓ ← → |
| Ataque y puntería | Automáticos por defecto; con `DISPARO AUTOMÁTICO` desactivado, apuntan al mouse y disparan con click izquierdo |
| Recarga, si corresponde | Automática |
| Selección de personaje | Click o flechas + Enter |
| Pausa | Esc (solo durante el combate; también reanuda) |
| Menú principal | `MENÚ PRINCIPAL` en el panel de pausa |
| Reinicio tras derrota | R o Enter |
| Elegir carta de mejora/tienda | 1–4 o flechas + Enter |
| Reroll en mejora/tienda | R |

El movimiento diagonal debe estar normalizado. El modo de apuntado con mouse es opcional: la partida debe seguir siendo jugable solo con movimiento y sin tocar el mouse.

## Personajes

Al iniciar cada partida se elige uno de tres combatientes. Cada uno tiene modificadores propios y un arma inicial distinta; los modificadores de daño, cadencia y alcance se aplican también a las armas compradas después.

La pantalla de selección presenta un catálogo con retrato, ficha, arma inicial y descripción. También guarda por identificador estable el **nivel máximo** y la **mejor oleada** alcanzados con cada combatiente, actualizándolos durante la partida y no sólo al finalizarla.

Vanguardia utiliza una hoja propia sin armas y con rig superior estable: torso, hombros, brazos y manos no se desplazan entre cuadros; únicamente cambian las piernas y la expresión. Para la prueba actual se representa una sola arma externa, montada sobre la zona superior de la cintura. Al apuntar hacia la izquierda se espeja para mantener la empuñadura abajo. Las armas adicionales siguen activas pero ocultas.

Cada personaje es un `CharacterData` en `resources/characters/` y su arma inicial es un `WeaponData` propio en `resources/weapons/starter_*.tres`. Las armas de tienda viven en `resources/weapons/`. Agregar un personaje o un arma es crear el recurso y sumarlo a la lista de rutas; no hay tablas duplicadas en el código. Las armas iniciales comparten el id de su versión de tienda para poder fusionarse, pero conservan stats y presentación propios.

Las armas tienen cuatro tiers. Comprar un arma que coincide en tipo y tier con una que ya tenés las **fusiona** en la siguiente, conservando las mejoras y liberando un espacio; el daño se duplica por tier, así que fusionar mantiene el daño total y gana un slot. La tienda sólo vende tier I: el resto se consigue combinando.

El alcance efectivo limita tanto la adquisición de objetivos como el recorrido físico del proyectil. Cada bala desaparece al recorrer `alcance del arma + bonificación de alcance`; aumentar la estadística amplía ambas distancias.

Las bonificaciones porcentuales son **aditivas**: las del personaje, las mejoras de nivel, los objetos y las mejoras de tienda se suman entre sí antes de aplicarse. Ninguna fuente multiplica el intervalo ni el daño final, porque eso hacía crecer el DPS de forma compuesta y el tiempo hasta matar caía de 0,74 s a 0,03 s en la oleada 20. Las bonificaciones planas (daño del personaje, alcance en píxeles) se suman aparte.

| Personaje | Vida | Velocidad | Daño | Cadencia | Alcance | Recolección | Arma inicial |
|---|---:|---:|---:|---:|---:|---:|---|
| Vanguardia | 14 | 270 | +1 | −15% | −10 px | — | Pistola de servicio |
| Explorador | 10 | 375 | — | +30% | −10 px | +40% | Pistola ligera |
| Tirador | 9 | 285 | +1 | −15% | +70 px | — | Rifle de precisión |

## Escenario

La arena se compone por capas procedurales: color y manchas del suelo, cuadrícula sutil, utilería pequeña, hitos, bordes y arquitectura. No utiliza una única imagen estirada, por lo que puede recolorearse por bioma y adaptarse a otras resoluciones. La franja superior contiene tres puertas numeradas; sus centros están disponibles mediante `top_gate_positions()` para convertirlas más adelante en rutas, salidas o puntos de aparición sin rehacer el arte.

## Enemigos y oleadas

Veinte oleadas de 20 s que crecen +5 s por oleada hasta 60 s. La oleada 20 dura 90 s y culmina con un jefe. Hay un máximo de 100 enemigos simultáneos y cada rol tiene vida, daño, velocidad y tamaño propios:

| Rol | Desde | Vida base | +Vida/oleada | Daño base | +Daño/oleada | Velocidad | Tamaño |
|---|---:|---:|---:|---:|---:|---:|---:|
| Perseguidor | 1 | 3 | 1,5 | 1 | 0,10 | 168 | 1,0× |
| Enjambre | 3 | 1 | 1,0 | 1 | 0,06 | 160 | 0,72× |
| Cargador | 4 | 6 | 2,5 | 1 | 0,14 | 125 | 1,12× |
| Tirador | 4 | 8 | 1,0 | 1 | 0,10 | 100 | 1,0× |
| Bruto | 7 | 14 | 5,0 | 2 | 0,20 | 85 | 1,4× |

- El **enjambre** aparece en tríos.
- La **oleada 1** genera grupos de 4–5 perseguidores desde el segundo 1 y repite cada 3 segundos (aproximadamente 28–35 apariciones). El patrón, el tamaño de grupo y el intervalo son propiedades exportadas.
- Las 20 oleadas usan grupos temporizados independientes definidos por `WaveDirector`: cada grupo establece rol, cantidad mínima/máxima, segundo inicial, intervalo y segundo final. Esto permite introducir una conducta por vez y superponer refuerzos sin depender de una tirada aleatoria global.
- Los enemigos aplican separación local suave durante la persecución: conservan la presión colectiva, pero sus siluetas no se apilan todas en el mismo punto.
- La probabilidad de material es 100 % en la primera oleada y desciende gradualmente hasta 70 % en la oleada 20, evitando que la mayor densidad multiplique descontroladamente la economía.
- Los árboles son unidades neutrales inmóviles y destructibles: desde el segundo 10 se comprueba su aparición cada 10 segundos, **mueren en 8 impactos** y dejan tres materiales y una probabilidad base del 20 % de entregar una caja, aumentada por Suerte. La frecuencia esperada parte de 0,50 árboles por comprobación y suma 0,33 por cada punto de Árbol obtenido mediante objetos. Las armas priorizan a los enemigos de combate y sólo apuntan a un árbol cuando no queda ninguna amenaza dentro del alcance. El contacto con un árbol no hace daño ni otorga invulnerabilidad.
- Cada golpe a un árbol lo sacude, lo destella y suelta hojas; al romperse estalla con su color verde.
- Las cajas deben recogerse físicamente durante el combate, con un radio magnético corto; las que queden en el suelo se recogen automáticamente al finalizar la oleada.
- El **cargador** avisa con un anillo pulsante antes de embestir.
- El **tirador** destella y crece ligeramente antes de disparar.
La vida de cada rol combina el tramo lineal de la tabla con un factor multiplicativo común (`enemy_health_growth`, 1,10): `(vida base + crecimiento × (oleada − 1)) × 1,06^(oleada − 1)`. El tramo lineal sostiene las primeras oleadas y el factor multiplicativo persigue la escalada del jugador, que crece sobre todo al sumar armas y mejoras.

- En dificultad alta aparecen tres **oleadas desafiantes**: la primera se sortea entre 11 o 12, la segunda entre 14 o 15 y la tercera entre 17 o 18. El prototipo usa un bruto élite con doble vida, más daño y tamaño, aura dorada, barra dorada y una caja garantizada al morir.
- Los **brutos** y el **jefe** muestran una barra de vida sobre el sprite, con color según el porcentaje restante (verde, amarillo, rojo). El rol se marca con `elite` en los datos.
- El **bruto** es lento, grande y resistente.
- El **jefe** de la oleada 20 se llama **El Coloso**, tiene 320 de vida, barra propia, cartel de entrada y lanza una volea radial de ocho proyectiles.

## Menú y progreso

La escena de arranque es `main_menu.tscn`. Desde ahí se inicia una partida, se continúa el último checkpoint, se abren los ajustes o se sale del juego. Los ajustes incluyen volumen maestro, música, vibración, pantalla completa y disparo automático (o apuntado manual con mouse), y se guardan junto al progreso. Al volver al menú desde la pausa se conserva oleada, tiempo restante, personaje, posición, estadísticas, economía, mejoras pendientes y arsenal. El progreso se guarda en `user://progress.cfg` —fuera del repositorio— y registra además la mejor oleada alcanzada, las partidas jugadas y las victorias. Una partida se cuenta una sola vez, tanto si se cierra al ganar como si se continúa en modo sin fin y después se pierde.

## Ciclo de juego previsto

1. Entrar en la arena con un personaje y su arma inicial.
2. Esquivar enemigos mientras las armas atacan automáticamente.
3. Eliminar enemigos y recoger materiales, que otorgan moneda y experiencia.
4. Subir de nivel durante la oleada: +1 punto de vida máxima automáticamente y una mejora pendiente, sin interrumpir el combate.
5. Sobrevivir hasta que termine el temporizador; en la oleada 20, derrotar al jefe o agotar los 90 s.
6. Elegir una mejora por cada nivel ganado y comprar equipamiento entre oleadas.
7. Repetir hasta completar la partida o morir.

En la versión completa se prevén 20 oleadas, hasta seis armas simultáneas, cuatro niveles de rareza, combinación de armas y diferentes personajes. Las mejoras de nivel se eligen entre tres opciones al finalizar la oleada. Gastar moneda no reduce la experiencia. Los materiales sin recoger al terminar una oleada pasan a una bolsa y se entregan con los drops de oleadas posteriores; recogerlos durante el combate los acredita al instante.

La armería del prototipo incluye armas con comportamientos diferenciados: la SMG prioriza cadencia y trazadoras rápidas, mientras que la escopeta doble dispara cuatro perdigones en cono con fuerte retroceso visual.

## Prototipo v0.0.1

El objetivo original era una única prueba de combate de 30 segundos, sin tiendas ni menús complejos. El prototipo actual supera ese alcance: encadena oleadas y termina en victoria al completar la número 20.

> **Ampliación autorizada:** el prototipo incorpora actualmente múltiples oleadas, personajes con modificadores propios, cinco roles enemigos con jefe final, selección básica de mejoras, pausa con estadísticas, una tienda con armas, objetos y rarezas, reroll y mejoras de armas, dificultad progresiva, enemigos a distancia y drops simples de objetos. Estas funciones siguen pendientes de validación jugable y no habilitan automáticamente el resto del roadmap.

- [x] Arena rectangular de 1448 × 1018, terreno decorativo exterior, muro irregular y cámara que sigue al jugador y puede asomarse fuera del área jugable.
- [x] Jugador provisional con sprite PNG simple y movimiento mediante flechas.
- [x] Límites de arena.
- [x] Enemigos que aparecen progresivamente y persiguen al jugador.
- [x] Pistola con detección automática del enemigo más cercano dentro del alcance.
- [x] Proyectiles, daño y eliminación de enemigos.
- [x] Materiales recolectables que otorgan moneda y XP.
- [x] Subida de nivel con +1 vida máxima.
- [x] Daño por contacto con invulnerabilidad temporal.
- [x] HUD: vida actual/máxima, XP, nivel, materiales, oleada y tiempo restante.
- [x] Victoria al completar la oleada 20, con opción de continuar en modo sin fin; derrota al llegar a 0 HP.
- [x] Reinicio inmediato.

### Parámetros base actuales

| Parámetro | Valor |
|---|---:|
| Tamaño de arena | 1448 × 1018 px (ventana 1280 × 720) |
| Banda exterior visible | 90 px más allá del área jugable |
| Vida base del jugador | 10 HP |
| Velocidad base | 300 px/s |
| Vida, daño y velocidad enemigos | Por rol (ver tabla de Enemigos y oleadas) |
| Aparición de enemigos | 1,15 s, −0,045 s por oleada, mínimo 0,40 s |
| Aparición en oleada 1 | 4–5 enemigos al segundo 1 y cada 3 s |
| Presión intra-oleada | ×1,65 al inicio y ×0,80 al cierre sobre el intervalo base, con curva de potencia 1,35 |
| Tope de tiradores / cargadores simultáneos | 6 / 5 |
| Coste de arma por espacio ocupado | +55 % por arma adicional |
| Escalado de precios de tienda por oleada | +8 % por oleada |
| Presión dentro de la oleada | Intervalo ×1,65 al inicio → ×0,80 al cierre, curva 1,35 |
| Límites de enemigos especiales | 6 tiradores y 5 cargadores simultáneos |
| Duración de oleada | 20 s, +5 s por oleada, tope 60 s; oleada 20: 90 s |
| Materiales por enemigo | 1 (2 durante las oleadas 1 a 8, para compensar la densidad del mapa) |
| Impactos para talar un árbol | 8 |
| Alcance de atracción de materiales | 260 px (×0,40 por Imán de campo) |
| Vida máxima por nivel | +1 HP, y +1 a la vida actual |
| Recuperación entre oleadas | 22 % de la vida máxima, más la regeneración extra de objetos |
| Crecimiento multiplicativo de vida enemiga | ×1,10 por oleada |
| Daño por mejora | +15 % aditivo sobre el daño base del arma |
| Crítico | 0 % base y ×2 de daño; +10 % por mejora, +12 % por objeto |
| Armadura | Reduce el daño recibido: `daño × 15 / (15 + armadura)`, mínimo 1 |
| Suerte | Mejora la rareza de objetos: +10 por mejora, +8 por objeto; desplaza el 70/25/5 hasta 10/54/36 |
| Esquiva | 0–60 %; los valores negativos cuentan como 0. Al esquivar hay 0,18 s de gracia |
| Cosecha | +1 material por oleada por mejora, cobrado antes de abrir la tienda |
| Regeneración continua | +0,5 HP por segundo por mejora; se acumula y nunca supera la vida máxima |
| Robo de vida | Hasta 30 %; 1 HP al acertar, 0,25 s de cooldown y sin curar de árboles |
| Velocidad de ataque por mejora | +10 % aditivo |
| Fórmula de velocidad de ataque | Aditiva: `intervalo / (1 + bonificación)`; +100 % reduce el intervalo a la mitad; piso de 0,08 s |
| Curva de XP | `experience_base + experience_growth × (nivel − 1)`; por defecto 5 + 5 |

Los valores siguen siendo ajustables desde el Inspector mediante propiedades exportadas. Las cifras por personaje y por rol están en las tablas de las secciones anteriores.

Respecto de Brotato, el prototipo cubre Max HP, daño, velocidad de ataque, crítico, alcance, armadura, velocidad, suerte, esquiva y cosecha. HP Regeneration combina la curación entre oleadas con regeneración continua por mejora; Life Steal está implementado con tope del 30 % y 0,25 s de cooldown; Melee Damage, Ranged Damage, Elemental Damage y Engineering no aplican todavía porque no hay armas de melé, elementos ni estructuras.

Los precios de armas aumentan un 75 % por cada espacio ya ocupado. Armas, objetos y servicios incorporan además un crecimiento de precio del 8 % por oleada. El objetivo es que completar los seis espacios sea una decisión de construcción progresiva y no una consecuencia automática de comprar todas las ofertas tempranas.

## Desarrollo y ejecución

En el repositorio se incluye Godot 4.7.2 estándar (`Godot_v4.7.2-stable_win64.exe`) junto a la carpeta del proyecto; los binarios están excluidos del control de versiones.

1. Ejecutar `Godot_v4.7.2-stable_win64.exe` desde la raíz del repositorio (o instalar la misma versión desde [godotengine.org](https://godotengine.org/download/windows/)).
2. En el gestor de proyectos, importar `Prey Protocol/project.godot`.
3. Pulsar **F5** para ejecutar el proyecto.
4. Utilizar las flechas para jugar y comprobar el comportamiento del prototipo.

Se usa el renderizador Compatibility, sin dependencias externas salvo las tipografías OFL incluidas en `assets/fonts/`.

### Arte provisional

Cada personaje y cada rol enemigo usa un PNG estático propio de 128 × 128 con contorno grueso. El código normaliza el lado mayor a 96 px en el jugador y 82 px en los enemigos; el hitbox se calibra por rol y no depende de esa normalización. Los cinco roles enemigos tienen siluetas distintas: estrella enfadada, insecto volador, mole con cuernos y patas, engranaje con un ojo y bruto ancho con hombreras. La animación se resuelve por código: respiración y balanceo en reposo; rebote, inclinación, compresión y volteo horizontal al desplazarse; transición suave entre estados y destello blanco al recibir daño. Como los PNG actuales ya incluyen piernas, se anima el cuerpo completo sin superponer extremidades adicionales. Las armas acompañan parcialmente el rebote sin alterar su puntería. Los sprites son originales y se pueden regenerar con `python tools/make_sprites.py`.

### Arte de referencia local

El proyecto puede cargar arte de referencia de Brotato desde una biblioteca externa, **fuera del repositorio**, para comparar proporciones, siluetas y legibilidad sin versionar recursos de terceros. El tamaño se normaliza por el **área opaca** de la textura, no por el lienzo: el arte de Brotato trae padding transparente y, escalado por el lienzo, el cuerpo quedaba a la mitad del sprite original.

Cada textura se resuelve en tres niveles, en este orden:

1. **Biblioteca externa**: la ruta absoluta configurada en `reference_root`, propiedad exportada de `scenes/main.tscn`. Por defecto apunta a la carpeta local `BrotatoAssetsOriginales`.
2. **Espejo interno**: `assets/reference_brotato/`, ignorada por Git, con los mismos archivos para equipos que no dispongan de la biblioteca maestra.
3. **Arte original**: los sprites PNG de Prey Protocol.

Los archivos externos se leen con `Image.load_from_file()` y `ImageTexture.create_from_image()`, y el resultado se cachea en memoria: las armas consultan la textura en cada aparición de enemigo, así que sin cache habría tirones en las oleadas densas.

Para comprobar qué nivel se está resolviendo:

```powershell
Godot_v4.7.2-stable_win64_console.exe --headless --path "Prey Protocol" --script res://tools/check_reference.gd
```

Imprime el tipo de textura de cada archivo: `ImageTexture` indica lectura desde la biblioteca externa y `CompressedTexture2D` el espejo interno.

Como la ruta absoluta no existe en otras máquinas, **este modo es exclusivamente de desarrollo**. Antes de exportar una build hay que desactivar `use_reference_art`; el juego cae entonces al espejo interno o al arte original. Ningún recurso de terceros forma parte distribuible del proyecto y deberá sustituirse por arte original antes de publicar.

### Simulación de balance

`tools/balance_sim.gd` juega solo en headless: esquiva enemigos, recoge materiales, elige mejoras y compra en la tienda. Imprime una línea por oleada con nivel, vida, armas, DPS estimado y tiempo hasta matar, y termina con el resultado de la partida.

```powershell
Godot_v4.7.2-stable_win64_console.exe --headless --path "Prey Protocol" --fixed-fps 60 --script res://tools/balance_sim.gd -- --waves=20
```

Parámetros opcionales (después de `--`): `--character=vanguard|scout|marksman`, `--spawn=1.15`, `--minspawn=0.4`, `--maxenemies=100`, `--opening=1.65`, `--closing=0.8`, `--slotcost=0.75`, `--wavecost=0.08`, `--recovery=0.15`, `--xpbase=5`, `--xpgrowth=5`, `--wavedur=20`, `--wavegrowth=5`, `--maxwavedur=60`, `--hpgrowth=1.10`, `--speed=1`, `--debugshop=1`.

Para comparar dos configuraciones con las mismas tiradas, pasar `--seed=N` **después** de `--`: la opción `--seed` de Godot no siembra el RNG global que usa el juego. Sin semilla, la tienda introduce variaciones grandes entre corridas.

### Regresiones rápidas

Los scripts `tools/*_regression.gd` validan puntos críticos en headless, sin abrir el editor:

```powershell
Godot_v4.7.2-stable_win64_console.exe --headless --path "Prey Protocol" --script res://tools/hitbox_regression.gd
```

- `hitbox_regression.gd`: contacto a 60/70 px con un enemigo quieto, radios de jugador, enemigo y árbol, y radio propio de cada bala.
- `tree_regression.gd`: los árboles caen al octavo impacto y el contacto sin daño no activa invulnerabilidad.
- `stats_regression.gd`: las estadísticas del HUD alimentan los cálculos reales de daño, cadencia, velocidad de ataque, alcance, suerte, esquiva, cosecha, regeneración y robo de vida.
- `save_regression.gd`: el checkpoint reconstruye oleada, tiempo, posición, economía y armas.
- `pause_regression.gd`: el jugador se congela al pausar y se reanuda correctamente.
- `data_regression.gd`: recursos de armas y personajes, ids, stats de los starters, presentación del rifle de tienda y fusión del Explorador.

### Capturas para revisión visual

`tools/screenshot.gd` instancia la partida, la puebla con enemigos y materiales, y guarda un PNG con el estado de juego. Sirve para revisar cambios visuales sin abrir el editor.

```powershell
Godot_v4.7.2-stable_win64_console.exe --path "Prey Protocol" --script res://tools/screenshot.gd -- --out=captura.png
```

Opciones útiles después de `--`: `--wave=12` cambia la oleada y el bioma, `--shop` abre la tienda, `--upgrade` abre la subida de nivel, `--select` deja la selección de personaje, `--arsenal` compra armas extra para revisar la tira de combate, `--trees` siembra árboles destructibles, `--item` abre el aviso de objeto encontrado, y `--intro` (con `--biome` o `--elite`) muestra los carteles de oleada, bioma y élite; `--lowhp` fuerza el aviso de vida baja, `--crit` activa críticos y `--boss` con `--bosstelegraph` muestra la carga del jefe.

### Organización técnica propuesta

```text
Prey Protocol/
├── project.godot
├── README.md
├── CHANGELOG.md
├── icon.svg
├── assets/
│   ├── fonts/
│   │   ├── ChakraPetch-SemiBold.ttf
│   │   ├── ChakraPetch-Bold.ttf
│   │   ├── Barlow-Regular.ttf
│   │   ├── Barlow-Medium.ttf
│   │   ├── Barlow-SemiBold.ttf
│   │   └── OFL-*.txt
│   └── sprites/
│       ├── player.png
│       ├── enemy.png
│       ├── enemy_ranged.png
│       ├── enemy_swarm.png
│       ├── enemy_charger.png
│       ├── enemy_brute.png
│       ├── boss.png
│       ├── character_vanguard.png
│       ├── character_scout.png
│       └── character_marksman.png
├── shaders/
│   ├── flash.gdshader
│   └── vignette.gdshader
├── resources/
│   ├── characters/
│   ├── weapons/
│   └── items/
├── scenes/
│   ├── main_menu.tscn
│   ├── main.tscn
│   ├── player.tscn
│   ├── enemy.tscn
│   ├── enemy_projectile.tscn
│   ├── gun.tscn
│   ├── projectile.tscn
│   ├── material.tscn
│   ├── item_pickup.tscn
│   ├── damage_number.tscn
│   ├── death_burst.tscn
│   ├── telegraph_ring.tscn
│   └── hud.tscn
├── scripts/
└── tools/
    ├── balance_sim.gd
    ├── check_reference.gd
    ├── data_regression.gd
    ├── hitbox_regression.gd
    ├── pause_regression.gd
    ├── save_regression.gd
    ├── stats_regression.gd
    ├── tree_regression.gd
    ├── screenshot.gd
    └── make_sprites.py
```

Las armas, los objetos y los personajes viven en `resources/` como recursos tipados (`WeaponData`, `ItemData`, `CharacterData`): agregar contenido es crear un `.tres` y sumarlo a la lista de rutas correspondiente. Las armas iniciales son variantes propias (`starter_*.tres`) con el mismo id que su versión de tienda para que la fusión funcione. La estructura es orientativa; debe adaptarse a los archivos reales. Usar escenas reutilizables, señales y recursos personalizados cuando aporten claridad. Mantener separados el movimiento, combate, generación de enemigos, estadísticas y HUD. Preparar el sistema de armas para seis espacios independientes sin implementarlos todos en esta fase.

## Control de versiones

Los cambios se agrupan en commits descriptivos. **La publicación (`git push`) requiere autorización explícita de la persona responsable en esa conversación**; no debe ejecutarse de forma automática ni como parte de un flujo rutinario. Los commits pueden acumularse localmente hasta recibir el visto bueno.

## Criterios de prueba

- El movimiento responde inmediatamente y mantiene velocidad uniforme en diagonal.
- Los enemigos generan presión sin bloquear injustamente al jugador.
- Los disparos, impactos y materiales son fáciles de distinguir.
- El daño no se aplica cada fotograma por contacto continuo.
- Los materiales no recogidos pasan a la bolsa sin pérdida de valor y reaparecen en oleadas posteriores.
- El HUD refleja los cambios reales del estado de partida.
- Ganar, perder y reiniciar no deja enemigos, proyectiles ni temporizadores residuales.
- La prueba invita a repetir la partida por su jugabilidad, incluso sin arte definitivo.

## Roadmap

| Versión | Objetivo |
|---|---|
| 0.0.1 | Movimiento, combate, recolección y experiencia básica |
| 0.0.2 | Múltiples oleadas y dificultad progresiva |
| 0.0.3 | Selección de mejoras al finalizar la oleada |
| 0.0.4 | Tienda y economía (en curso) |
| 0.0.5 | Hasta seis armas simultáneas |
| 0.0.6 | Personajes jugables con atributos propios (en curso) |
| 0.0.7 | Objetos pasivos, rarezas y bonificaciones (en curso) |
| 0.0.8 | Diseño gráfico y sonido originales |
| 0.0.9 | Balance y optimización |
| 0.1.0 | Primera demo completa |

No avanzar a la siguiente fase hasta validar la jugabilidad de la anterior. Las versiones y cantidades son objetivos provisionales.

## Referencias de diseño

- [Brotato Wiki](https://brotato.wiki.spellsandguns.com/Brotato_Wiki)
- [Armas](https://brotato.wiki.spellsandguns.com/Weapons)
- [Estadísticas](https://brotato.wiki.spellsandguns.com/Stats)
- [Experiencia](https://brotato.wiki.spellsandguns.com/Experience)
- [Materiales](https://brotato.wiki.spellsandguns.com/Materials)
- [Mejoras](https://brotato.wiki.spellsandguns.com/Upgrades)
- [Oleadas](https://brotato.wiki.spellsandguns.com/Waves)
- [Chakra Petch (OFL 1.1)](https://fonts.google.com/specimen/Chakra+Petch)
- [Barlow (OFL 1.1)](https://fonts.google.com/specimen/Barlow)
- [Documentación de Godot](https://docs.godotengine.org/)

## Propiedad intelectual

Las tipografías Chakra Petch y Barlow se distribuyen bajo SIL Open Font License 1.1; sus licencias están en `assets/fonts/OFL-*.txt`. El resto de los recursos gráficos es original o se genera por código.

Las referencias son guías de diseño, no autorizaciones para reproducir recursos protegidos. No copiar código, sprites, música, sonidos, textos, personajes ni diseños distintivos de otras franquicias. Usar recursos originales o con licencias compatibles y documentar su procedencia. La disponibilidad comercial y marcaria del título provisional no ha sido verificada. La licencia del proyecto queda pendiente de definición.

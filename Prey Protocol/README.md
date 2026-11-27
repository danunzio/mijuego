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
- **Simplicidad:** durante el combate solo se controla el movimiento.
- **Combate automático:** todas las armas apuntan y atacan automáticamente según su alcance y cadencia; no hay disparo, puntería ni recarga manual.
- **Arenas simples:** superficies rectangulares, cámara fija, sin exploración ni obstáculos complejos.
- **Progresión y rejugabilidad:** recursos, niveles, armas y mejoras que permitan construir configuraciones diferentes.
- **Respuesta inmediata:** movimiento preciso, impactos legibles, recolección satisfactoria y reinicio rápido.

## Controles

| Acción | Control |
|---|---|
| Movimiento | Flechas ↑ ↓ ← → |
| Ataque y puntería | Automáticos |
| Recarga, si corresponde | Automática |
| Pausa | Esc |
| Reinicio tras derrota | R o Enter |

El movimiento diagonal debe estar normalizado. No incorporar habilidades manuales, botones de ataque ni controles de puntería.

## Personajes

Al iniciar cada partida se elige uno de tres combatientes. Cada uno tiene modificadores propios y un arma inicial distinta; los modificadores de daño, cadencia y alcance se aplican también a las armas compradas después.

| Personaje | Vida | Velocidad | Daño | Cadencia | Alcance | Recolección | Arma inicial |
|---|---:|---:|---:|---:|---:|---:|---|
| Vanguardia | 14 | 270 | +1 | −15% | −20 px | — | Pistola de servicio |
| Explorador | 9 | 375 | — | +30% | −30 px | +40% | Pistola ligera |
| Tirador | 9 | 285 | +1 | −15% | +70 px | — | Rifle de precisión |

## Ciclo de juego previsto

1. Entrar en la arena con un personaje y su arma inicial.
2. Esquivar enemigos mientras las armas atacan automáticamente.
3. Eliminar enemigos y recoger materiales, que otorgan moneda y experiencia.
4. Subir de nivel durante la oleada: +1 punto de vida máxima automáticamente, sin interrumpir el combate.
5. Sobrevivir hasta que termine el temporizador.
6. Elegir mejoras pendientes y comprar equipamiento entre oleadas.
7. Repetir hasta completar la partida o morir.

En la versión completa se prevén 20 oleadas, hasta seis armas simultáneas, cuatro niveles de rareza, combinación de armas y diferentes personajes. Las mejoras de nivel se eligen entre tres opciones al finalizar la oleada. Gastar moneda no reduce la experiencia. Los materiales sin recoger al terminar una oleada pasan a una bolsa y se entregan con los drops de oleadas posteriores; recogerlos durante el combate los acredita al instante.

## Prototipo v0.0.1

El objetivo original era una única prueba de combate de 30 segundos, sin tiendas ni menús complejos. El prototipo actual supera ese alcance: encadena oleadas y termina en victoria al completar la número 20.

> **Ampliación autorizada:** el prototipo incorpora actualmente múltiples oleadas, selección básica de mejoras, pausa con estadísticas, una tienda con armas, objetos y rarezas, reroll y mejoras de armas, dificultad progresiva, enemigos a distancia y drops simples de objetos. Estas funciones siguen pendientes de validación jugable y no habilitan automáticamente el resto del roadmap.

- [x] Arena rectangular de 1280 × 720 y cámara fija.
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

### Parámetros de balance iniciales

| Parámetro | Valor provisional |
|---|---:|
| Vida inicial | 10 HP |
| Velocidad del jugador | 300 px/s |
| Velocidad del enemigo | 120 px/s |
| Vida del enemigo | 3 HP |
| Daño del enemigo | 1 HP |
| Daño de la pistola | 1 HP |
| Intervalo de disparo | 0,4 s |
| Alcance | 250 px |
| Intervalo de aparición de enemigos | 1 s |
| Duración de oleada | 30 s |
| Materiales por enemigo | 1 |
| Vida máxima por nivel | +1 HP |

Los valores deben ser ajustables desde el Inspector mediante propiedades exportadas. La curva exacta de XP y el efecto del aumento de vida máxima sobre la vida actual quedan pendientes de validación.

## Desarrollo y ejecución

En el repositorio se incluye Godot 4.7.2 estándar (`Godot_v4.7.2-stable_win64.exe`) junto a la carpeta del proyecto; los binarios están excluidos del control de versiones.

1. Ejecutar `Godot_v4.7.2-stable_win64.exe` desde la raíz del repositorio (o instalar la misma versión desde [godotengine.org](https://godotengine.org/download/windows/)).
2. En el gestor de proyectos, importar `Prey Protocol/project.godot`.
3. Pulsar **F5** para ejecutar el proyecto.
4. Utilizar las flechas para jugar y comprobar el comportamiento del prototipo.

Se usa el renderizador Compatibility, sin dependencias externas.

### Arte provisional

Jugador y enemigos usan un único PNG estático de 128 × 128 con contorno grueso. La animación se resuelve por código: inclinación al desplazarse, estiramiento y aplanado según la velocidad, volteo horizontal según la dirección y destello blanco al recibir daño. Los sprites son originales y se pueden regenerar con `python tools/make_sprites.py`.

### Simulación de balance

`tools/balance_sim.gd` juega solo en headless: esquiva enemigos, recoge materiales, elige mejoras y compra en la tienda. Imprime una línea por oleada con nivel, vida, armas, DPS estimado y tiempo hasta matar, y termina con el resultado de la partida.

```powershell
Godot_v4.7.2-stable_win64_console.exe --headless --path "Prey Protocol" --fixed-fps 60 --script res://tools/balance_sim.gd -- --waves=20
```

Parámetros opcionales (después de `--`): `--character=vanguard|scout|marksman`, `--enemyhp=2`, `--hpwave=1`, `--enemydmg=1`, `--damagestep=4`, `--spawn=1.0`, `--minspawn=0.35`, `--maxenemies=100`, `--recovery=0.15`, `--xpbase=5`, `--xpgrowth=5`, `--wavedur=30`, `--wavegrowth=5`, `--maxwavedur=60`, `--speedwave=1.0`, `--maxspeed=60`, `--speed=1`.

### Organización técnica propuesta

```text
Prey Protocol/
├── project.godot
├── README.md
├── CHANGELOG.md
├── icon.svg
├── assets/
│   └── sprites/
│       ├── player.png
│       ├── enemy.png
│       ├── enemy_ranged.png
│       ├── character_vanguard.png
│       ├── character_scout.png
│       └── character_marksman.png
├── shaders/
│   └── flash.gdshader
├── scenes/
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
│   └── hud.tscn
├── scripts/
└── tools/
    ├── balance_sim.gd
    └── make_sprites.py
```

La estructura es orientativa; debe adaptarse a los archivos reales. Usar escenas reutilizables, señales y recursos personalizados cuando aporten claridad. Mantener separados el movimiento, combate, generación de enemigos, estadísticas y HUD. Preparar el sistema de armas para seis espacios independientes sin implementarlos todos en esta fase.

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
- [Documentación de Godot](https://docs.godotengine.org/)

## Propiedad intelectual

Las referencias son guías de diseño, no autorizaciones para reproducir recursos protegidos. No copiar código, sprites, música, sonidos, textos, personajes ni diseños distintivos de otras franquicias. Usar recursos originales o con licencias compatibles y documentar su procedencia. La disponibilidad comercial y marcaria del título provisional no ha sido verificada. La licencia del proyecto queda pendiente de definición.

# Claudito para Omarchy

Un muñequito en pixel art para [Omarchy](https://omarchy.org/) que muestra lo
que está haciendo [Claude Code](https://claude.com/claude-code), con un
sombrero o casco distinto para cada tipo de trabajo, y un widget en la barra con
los límites y el uso de tu plan de Claude.

*[Read in English](README.md)*

![Claudito en el escritorio y su panel de la barra](preview.png)

Es la versión solo para Omarchy de
[Claudito](https://github.com/coricogit/claudito), que también tiene widgets
para KDE Plasma 6.

| Claude Code está… | Sombrero | Animación |
|---|---|---|
| Pensando en tu mensaje | Gorro con hélice | Gira la hélice, mira arriba, "…" |
| Editando o escribiendo archivos | Casco de obra | Martillea |
| Ejecutando comandos | Casco de minero | Teclea rápido, con la linterna |
| Leyendo o buscando código | Gorra de detective | Pasa la lupa |
| Buscando en la web | Salacot de explorador | Camina |
| Dirigiendo subagentes | Gorra de capitán | Señala adelante |
| Planificando tareas | Sombrero de mago | Destellos |
| Creando artifacts, skills, llamadas MCP | Boina | Pinta |
| Compactando la conversación | — | Aplasta una caja de papeles |
| Esperando tu permiso o respuesta | (se queda el sombrero) | Saluda, globo "!" con lo que quiere hacer ("Quiere ejecutar" y el comando) |
| Falló una herramienta | — | Gota de sudor |
| Terminó | Gorro de fiesta | Salta con estrellas |
| Nada en 10 minutos | Gorro de dormir | Zzz |

## Qué incluye

- **En la barra**: un mini Claudito y cuánto llevas de la ventana de 5 horas.
  Da saltitos mientras Claude Code trabaja, suda a partir del 80 % de un límite
  del plan y le sale un **!** naranja cuando Claude Code te está esperando. Al
  pasar el ratón ves los dos límites y cuándo se reinician. Con el ritmo de la
  última media hora calcula también cuándo llegarás al 100 % de la ventana de
  5 horas: si es antes del reinicio, la barra muestra la hora (`62% → 15:40`) y
  Claudito empieza a sudar antes. Al hacer clic muestra:
  - tu plan y tu cuenta (el email queda oculto hasta que haces clic)
  - los límites del plan: ventana de 5 horas y semanal, con cuándo se reinicia cada una
  - el ritmo de la semana: una rayita marca dónde irías a un ritmo parejo hasta
    el reinicio, y debajo cuánto puedes gastar por día y si vas por encima o por
    debajo. Si vas 10 puntos por encima (pasado el 25 %), Claudito suda y te avisa
    una vez esa semana
  - la sesión actual de Claude Code: nombre, modelo, proyecto, contexto usado,
    tiempo, líneas cambiadas y coste equivalente en API
  - la línea del día: una franja con lo que hizo Claude Code y cuándo, con el
    color de cada sombrero, y cuánto tiempo dedicó a cada cosa
  - tokens escritos y leídos, respuestas y sesiones de hoy, 7 y 30 días, una
    gráfica de 14 días y los proyectos y modelos que más usas
  - un calendario de actividad de las últimas 20 semanas, tu racha de días
    seguidos y algunos logros
  - los ajustes del muñequito del escritorio, su aspecto, su ropa de estación,
    los avisos y los sonidos
- **En el escritorio**: Claudito en una esquina de la pantalla, debajo de tus
  ventanas como un widget de escritorio, con un bocadillo de lo que está
  haciendo y en qué proyecto (o el rótulo clásico debajo, siempre o solo cuando
  algo cambia). Desde el panel de la barra puedes ocultarlo, ponerlo encima de
  las ventanas y elegir su pantalla (o todas), esquina, tamaño y color (coral,
  Kanagawa, menta, medianoche o el acento de tu tema de Omarchy). Se oculta
  mientras una ventana a pantalla completa cubre su pantalla.
  - **Un Claudito por sesión**: la que más te necesita se queda en la esquina
    y las demás despiertas a su lado, hacia fuera, con su proyecto debajo (en
    naranja mientras alguna te espera).
  - **Los subagentes** lo siguen como Clauditos pequeños, cada uno con el
    sombrero de lo que está haciendo.
  - **Un cartel de madera** al terminar una tarea: cuánto tardó, líneas
    añadidas y quitadas, archivos, comandos y errores.
  - **Una batería** sobre la cabeza con el límite del plan más cerca de
    agotarse, a partir del 80 % (o al pasar el ratón). Desde el 80 % suda
    mientras trabaja, y al 100 % se echa una siesta hasta que el límite se
    reinicia, diciendo a qué hora.
  - **Haz clic** en un Claudito para ir a la ventana de la terminal o la app
    de su sesión; el principal lo hace mientras te espera o acaba de terminar,
    y si no, solo le das un toque.
- **Estaciones y fechas especiales**: Claudito se viste según la estación de
  donde vives (por el país de tu zona horaria, así que acierta en los dos
  hemisferios) y en fechas especiales (Navidad, Halloween, Día de Muertos,
  San Valentín y fiestas patrias). El gorro sale cuando no lleva uno de
  trabajo; el traje, siempre. En el panel puedes elegir otra estación o
  desactivar fechas especiales o cualquiera de las dos prendas.

  | Estación | Gorro | Traje |
  |---|---|---|
  | Primavera | Corona de flores | Peto de jardinero |
  | Verano | Sombrero de paja | Camisa hawaiana |
  | Otoño | Gorro de bellota con una hoja | Suéter tejido |
  | Invierno | Gorro de lana con pompón | Bufanda |

- **Avisos**, durante 5 segundos, cuando Claude lleva más de 5 segundos
  esperándote y cuando termina una tarea de un minuto o más. De los permisos en
  la aplicación de escritorio de Claude avisa ella misma.
- **Sonidos** (apagados hasta que los enciendas): melodías de 8 bits, con
  `pw-play`, cuando una sesión empieza a esperarte y cuando termina una tarea
  de 10 segundos o más.
- **No molestar**: mientras las notificaciones están silenciadas, Claudito se
  oculta y no suena ni avisa (puedes desactivarlo en el panel).
- **Juegos**: Claudito se aparta del monitor donde hay un juego, aunque no esté
  a pantalla completa (Omarchy etiqueta las ventanas de juegos; se puede
  desactivar).
- **Varias sesiones**: primero se muestra la que te necesita, después las que
  trabajan y al final las inactivas.

El panel sigue el tema y el idioma de Omarchy (inglés y español) y se maneja con
el teclado (`j`/`k`, `h`/`l`, Enter).

## Instalación

Necesitas Omarchy, Python 3 y `jq` (los dos vienen con Omarchy).

```bash
omarchy plugin add https://github.com/coricogit/omarchy-claudito.git --enable
```

Eso añade el plugin y lo pone en la barra. Después abre su panel y pulsa
**Conectar con Claude Code**. Nada toca tus ajustes de Claude Code hasta que lo
pulses.

Al conectar se añade `claudito-hook` como hook asíncrono y
`claudito-statusline` como status line en `~/.claude/settings.json`. Respeta el
resto de tus ajustes y hooks, no toca una status line que ya tengas y guarda
una copia privada en `settings.json.claudito-backup`. Desde la terminal, el
mismo paso es `~/.config/omarchy/plugins/corico.claudito/setup`.

Las sesiones nuevas de Claude Code usan los hooks automáticamente. En una sesión
que ya estaba abierta, ejecuta `/hooks` una vez.

¿Vienes de una versión anterior? El panel te pide conectar otra vez, para añadir
los hooks de subagentes y de compactación (`SubagentStart`, `SubagentStop`,
`PreCompact`).

Para actualizar: `omarchy plugin update corico.claudito`.

Para mostrar u ocultar el muñequito con un atajo, asigna
`omarchy-shell corico.claudito toggle`; para `SUPER+ALT+C`, añade esto a
`~/.config/hypr/bindings.lua`:

```lua
o.bind("SUPER + ALT + C", "Toggle Claudito", "omarchy-shell corico.claudito toggle")
```

 Para pasarlo a otra pantalla:
`omarchy-shell corico.claudito monitor DP-2` (los nombres salen de `hyprctl monitors`),
o `omarchy-shell corico.claudito monitor all` para tenerlo en todas.

## Desinstalación

```bash
~/.config/omarchy/plugins/corico.claudito/setup --remove
omarchy plugin remove corico.claudito
```

La primera línea quita el hook y la status line de `~/.claude/settings.json`.
Si te la saltas no se rompe nada: cada comando comprueba que su script sigue
ahí y no hace nada cuando el plugin ya no está, así que puedes limpiar
`settings.json` más tarde.

## Cómo funciona

`claudito-hook` se ejecuta en los eventos de sesión, mensaje, herramientas,
notificaciones, fin, subagentes y compactación. Guarda la actividad de cada
sesión (y de sus subagentes, y lo que cambió en su último turno) en
`$XDG_RUNTIME_DIR/claudito/state.json` (una carpeta en RAM que solo puede leer tu
usuario) y `claudito-watch`, que funciona mientras lo hace el plugin, decide a
partir de él qué mostrar. Ningún hook avisa cuando respondes a un permiso,
pulsas Esc o cierras la terminal, así que también mira el estado que Claude
Code guarda en `~/.claude/sessions`. Esa carpeta es interna de Claude Code: si
cambia, Claudito vuelve a usar solo los hooks. El rótulo muestra nombres de archivo, patrones de búsqueda,
dominios web y la descripción de los comandos de terminal, nunca el contenido
de los archivos.

Los límites del plan y la sesión en vivo salen de la status line de Claude
Code, que `claudito-statusline` guarda al lado, así que se actualizan mientras
Claude Code está abierto. El historial sale de tus transcripciones locales en
`~/.claude/projects` (las lee `claudito-usage` y las guarda en caché en
`~/.cache/claudito`) y la cuenta, de `claude auth status`.

Solo una cosa sale de tu computadora: cuando ninguna status line ha reportado
en 5 minutos, `planusage.py` le pide los límites del plan a Anthropic
(`api.anthropic.com/api/oauth/usage`), como mucho cada 5 minutos, con la sesión
de Claude Code y solo para leer. Se apaga con **Pedir límites a Anthropic** en el panel.

Si el hook falla, lo deja escrito en `hook.log`, junto a `state.json`.
Pruebas: `python3 tests/test_claudito.py`.

Para ir a la ventana de una sesión, `claudito-watch` le pasa al shell el
proceso de la sesión y sus padres (de `/proc`), y el shell busca el primero que
tenga una ventana de Hyprland. El calendario de actividad y los logros cuentan
todas las transcripciones que guarda `~/.claude/projects`, no solo los últimos
30 días.

Tus ajustes se guardan en `~/.local/state/claudito/omarchy.json`.

## Licencia

[MIT](LICENSE).

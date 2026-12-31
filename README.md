# Assistant Button Visualizer

Shows the spell Blizzard's **Assistant Button** (Single-Button Assistant) suggests anywhere
on your screen, as a free icon you can place where your eyes already are.

Supports **World of Warcraft retail** (Midnight).

## How it works

The addon asks the game's assisted combat system which spell it suggests next and shows
its icon. Nothing is placed on your action bars.

> [!NOTE]
> Versions 1.x kept the Assistant Button spell in an action slot (88 by default). 2.0
> removes it from that slot once, on the first login, if it is still there.

## Features

- **Movable button**: from the game's Edit Mode, with `/abv move` or the *Move*
  button in the options. Lock it to let clicks go through.
- **Profiles**: one shared by every character, one per character or one per
  specialization, with copy and reset.
- **Visibility**: always, in combat, with a hostile target or in instances; optionally
  hidden while mounted and when there is no suggestion.
- **Look**: icon shape (square, rounded, circle or a soft circle that fades out), icon
  size, opacity in and out of combat, fade time, thin or action button border, cropped
  icon edges and a flash when the suggestion changes.
- **Range and usability tint**: red out of range, blue without enough power and grey
  when it cannot be used, like the default action buttons.
- **Addon language**: game language, English or Spanish.

## Options

`/abv` (or Game Menu → Options → AddOns → Assistant Button Visualizer, or the minimap
addons menu).

## Commands

| Command | Description |
| --- | --- |
| `/abv` | Open the options. |
| `/abv move` | Move the button; right click it or press Escape to finish. |
| `/abv reset` | Move the button back to the center of the screen. |
| `/abv help` | List the commands. |

## Development

How to take part is in [CONTRIBUTING.md](CONTRIBUTING.md).

Once after cloning, install the tools and turn on the git hooks (needs Node.js, the version in `.nvmrc`):

```powershell
./tools/setup.ps1
```

`npm run check` runs every check: the linter (luacheck), the formatter (StyLua), the TOC, the texts, the tests of the
tools and the ones of the addon. The CI runs the same ones on every pull request, and keeps the packaged addon.

To load the working copy in the game, link it into the AddOns folder of Retail, and `/reload` after each change:

```powershell
./tools/link-wow.ps1                                   # the default WoW folder
./tools/link-wow.ps1 -WowRoot "D:\World of Warcraft"   # another one
./tools/link-wow.ps1 -Remove                           # remove the link
```

How a change is made is in [docs/WORKFLOW.md](docs/WORKFLOW.md), what the game answers in
[docs/KNOWLEDGE.md](docs/KNOWLEDGE.md), and what is still to be done in [docs/ROADMAP.md](docs/ROADMAP.md).

## License

GNU Lesser General Public License v3.0 (LGPL-3.0). See [LICENSE](LICENSE) for the LGPL terms and [COPYING](COPYING) for the GNU GPL v3 they build on.

---

## Español

Muestra en cualquier parte de la pantalla el hechizo que sugiere el **Botón Asistente**
de Blizzard, como un icono que puedes colocar donde ya miras.

Compatible con **World of Warcraft retail** (Midnight).

El addon pregunta al sistema de combate asistido del juego qué hechizo sugiere y muestra
su icono, sin colocar nada en tus barras. Las versiones 1.x guardaban el hechizo en una
casilla de acción (la 88 por defecto); la 2.0 lo quita de esa casilla una vez, al
conectar, si sigue ahí.

### Características

- **Botón movible**: desde el Modo Edición del juego, con `/abv move` o con el
  botón *Mover* de las opciones. Bloquéalo para que los clics lo atraviesen.
- **Perfiles**: uno compartido, uno por personaje o uno por especialización, con copiar
  y restablecer.
- **Visibilidad**: siempre, en combate, con un objetivo hostil o en instancias; opcional
  ocultarlo en montura y cuando no hay sugerencia.
- **Aspecto**: forma del icono (cuadrado, redondeado, círculo o círculo difuminado),
  tamaño, opacidad dentro y fuera de combate, tiempo de fundido, borde fino o de botón de
  acción, icono recortado y destello al cambiar la sugerencia.
- **Color según alcance y uso**: rojo fuera de alcance, azul sin recurso suficiente y gris
  cuando no se puede usar.
- **Idioma del addon**: el del juego, inglés o español.

### Comandos

| Comando | Descripción |
| --- | --- |
| `/abv` | Abre las opciones. |
| `/abv move` | Mueve el botón; clic derecho o Escape para terminar. |
| `/abv reset` | Devuelve el botón al centro de la pantalla. |
| `/abv help` | Muestra los comandos. |

<div align="center">

```text
      ..-+-...                                                   ...-=:...    
      *%*:#@*.                                                  ..%%+=@%:..   
   .-#-.....%%#....                                         ....%%*.....**..  
 .:#*........:%@@:.. ....                            ........+@%*........=#-..
.-#####%%#############%%%%@%+:......       ......=%@%%%%%########%##########+ 
.:#%###%+................:-=*%%%%#-........-#%%%%*=-:................+######+.
 ..-%#%. .......................*%%%%%%%%%%%%*.........................%%#+.. 
   .:%%..........................:%%%%##%%%%-..........................%%=..  
    .%%...........................%%.  ...%%...........................%%..   
    .+%:..........................%*..   .+%:..........................%#.    
    ..#*.........................=%...    .%+.........................=%..    
      =%:.......................:%*        +%:........................%*.     
      .#%.......................%%.       ..%%.......................#%..     
       .#%.....................#%..        ..%%.....................#%.       
        .=%#-................+%%...        ...%%*.................*%*..       
         ..:#%%##+-:::::-+#%%%:.              .:#%%#=-::::::=*#%%#=....       
            ....::-=++++=-:.....               ....:-=****+--:.....           
```

# Neovim minimal config

**`mini.deps` · Lua · Linux + macOS · Omarchy**

[![Neovim](https://img.shields.io/badge/Neovim-%E2%89%A5%200.11.3-57A143?logo=neovim&logoColor=white)](https://neovim.io)
[![Lua](https://img.shields.io/badge/Lua-5.1-2C2D72?logo=lua&logoColor=white)](https://www.lua.org)
[![mini.deps](https://img.shields.io/badge/plugins-mini.deps-F7B731)](https://github.com/echasnovski/mini.nvim/blob/main/readme.md#minideps)
[![License](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

</div>

Configuración mínima y portable (Linux + macOS) gestionada con
[mini.deps](https://github.com/echasnovski/mini.nvim/blob/main/readme.md#minideps).

## ✨ Qué incluye

- **Gestor de plugins**: `mini.deps` (instala en `stdpath('data')/site/pack/deps`).
- **mini.nvim**: `mini.icons`, `mini.pairs`, `mini.ai`, `mini.comment`,
  `mini.surround` y `mini.hipatterns` (resalta colores `hsl()`).
- **Snacks** (`snacks.nvim`): dashboard con cabecera ASCII, `picker` para
  búsquedas/archivos recientes y `explorer` para el explorador de archivos,
  además de notificaciones e `input`. En el dashboard, `:` abre todos los
  comandos con Telescope.
- **Telescope**: pickers adicionales con `telescope-fzf-native` y
  `telescope-file-browser` (atajos `;f`, `;r`, `sf`, etc.).
- **git.nvim**: blame (`<leader>gb`) y abrir archivos en el repositorio
  (`<leader>go`).
- **gitsigns.nvim**: signos de cambios en el gutter y blame inline de la
  línea actual al estilo GitLens (`<leader>gB` para mostrar/ocultar).
- **LSP**: `mason.nvim` + `mason-lspconfig.nvim` + `nvim-lspconfig`.
  - `vtsls`: TypeScript y JavaScript (`.ts`, `.tsx`, `.js`, `.jsx`).
  - `intelephense`: PHP.
  - `sqls`: SQL (se instala fuera de Mason, ver requisitos).
  - `lua_ls`, `pyright`, `jsonls`, `yamlls`, `bashls`.
- **Treesitter**: `nvim-treesitter` con parsers para Lua, Vim, Bash, Python,
  Markdown, JSON, YAML, TypeScript, TSX, JavaScript, JSDoc, PHP, PHPDoc, SQL,
  HTML y CSS. Usa la rama `main` en Neovim >= 0.12 y la rama `master` en
  Neovim 0.11.
- **Lector de Markdown**: `render-markdown.nvim` renderiza Markdown dentro de
  Neovim (títulos, listas, tablas, bloques de código, checkboxes, enlaces),
  usando treesitter y `mini.icons`. Incluye visor flotante (`:MarkdownFloat` /
  `<leader>mf`).
- **Temas**: todos los colorschemes de Omarchy, con soporte para el cambio de
  tema en caliente de Omarchy. Fuera de Omarchy (macOS) usa `tokyonight-night`
  por defecto.
- **Transparencia** (`plugin/after/transparency.lua`) y portapapeles remoto de
  Omarchy (`lua/config/remote_clipboard.lua`) conservados.
- **Paneles de agentes**: layout sin plugins con editor 1/2 + dos terminales de
  agentes de IA 1/4 cada uno (`:Agents` / `<leader>aa`), con agentes
  configurables por máquina.

## 📦 Requisitos

### 🐧 Linux (Omarchy)

- Neovim >= 0.11.3 (recomendado 0.12+)
- `git`, `curl`, `tar` y compilador C (`gcc`/`cc`).
- Con Neovim >= 0.12, `tree-sitter` CLI para `nvim-treesitter` `main`.

### 🍎 macOS

```sh
brew install neovim git ripgrep
xcode-select --install          # compilador C para los parsers de treesitter
brew install tree-sitter-cli    # solo necesario con Neovim >= 0.12
```

Si tu Neovim de Homebrew es 0.11, no necesitas `tree-sitter-cli`: la config
detecta la versión y usa la rama `master` de nvim-treesitter automáticamente.
`ripgrep` es recomendable para la búsqueda en proyecto (`<leader>fg`). Para los
servidores LSP de Mason que son paquetes npm (`pyright`, `vtsls`, `intelephense`,
`jsonls`, `yamlls`, `bashls`) necesitas `node`/`npm`. El servidor LSP de PHP
(`intelephense`) funciona con Node; para ejecutar proyectos PHP necesitarás
`php` en el sistema (`brew install php` en macOS; `omarchy pkg add php` en
Omarchy).

### 📝 Markdown

Al abrir un `.md` se renderiza solo (en modo normal; la línea del cursor se ve
en crudo). Necesita una Nerd Font en la terminal para los iconos. Comandos:

- `:RenderMarkdown toggle` — activar/desactivar el render (global).
- `:RenderMarkdown buf_toggle` — activar/desactivar solo en el buffer actual
  (también `<leader>mp`).
- `:RenderMarkdown preview` — abrir una vista renderizada al lado.
- `:RenderMarkdown` — activar.
- `:MarkdownFloat` (o `<leader>mf`) — visor flotante del buffer Markdown actual.
  También acepta un archivo: `:MarkdownFloat ruta/al/artefacto.md`.
- `:AgentsStatus` (o `<leader>as`) — ventana flotante con el estado de los
  agentes locales, sesiones de Claude Code y trabajos en segundo plano.

Opcional: para renderizar fórmulas LaTeX instala el parser `latex`
(`:TSInstall latex`) y alguno de los conversores `utftex` (libtexprintf) o
`pylatexenc`; sin ellos el resto de Markdown se renderiza igual.

### 🗄️ SQL (`sqls`)

`sqls` no se instala desde Mason (Mason lo compila con Go). Solo tiene que estar
en el `PATH`; Neovim lo habilita igualmente:

```sh
# macOS (Apple Silicon o Intel): instalar Go y sqls
brew install go
go install github.com/sqls-server/sqls@latest
# asegúrate de tener ~/go/bin en el PATH

# Linux: esta máquina ya lo tiene en ~/.local/bin/sqls (binario oficial)
```

Sin archivo de configuración `sqls` arranca en modo básico y avisa
`LSP[sqls] no database connection`. Para conexiones a bases de datos crea
`~/.config/sqls/config.yml` (por ejemplo con una entrada `sqlite3`, `mysql` o
`postgresql`); `sqls` lo detecta como marcador de proyecto.

En macOS el portapapeles usa `pbcopy`/`pbpaste` (opción `clipboard=unnamedplus`)
solo si no estás en tmux/SSH; en remoto se mantiene el proveedor OSC 52/Wayland
de Omarchy.

La configuración no tiene rutas ni binarios específicos de Linux, salvo el
soporte de temas de Omarchy, que se desactiva solo si no existe el enlace
`~/.local/state/omarchy/current`.

## 🚀 Uso

- `:DepsUpdate` — actualizar plugins (con confirmación).
- `:DepsUpdate!` — actualizar sin confirmación.
- `:DepsClean` — borrar plugins que ya no estén en la config.
- `:DepsSnapSave` / `:DepsSnapLoad` — guardar/cargar versiones.
- `:Mason` — gestionar servidores LSP.
- `:TSInstall <lenguaje>` — instalar parsers de treesitter (los de la lista ya
  se instalan solos al arrancar).

## 🧩 Lenguajes incluidos

| Lenguaje | Treesitter | LSP | Notas |
|---|---|---|---|
| TypeScript / JavaScript / TSX | `typescript`, `tsx`, `javascript`, `jsdoc` | `vtsls` | Requiere `node`/`npm` |
| PHP | `php`, `phpdoc` | `intelephense` | LSP vía Node; `php` solo para ejecutar proyectos |
| SQL | `sql` | `sqls` | `sqls` en el PATH; conexiones en `~/.config/sqls/config.yml` |

## ⌨️ Atajos principales (leader = Espacio)

| Atajo | Acción |
|---|---|
| `<leader>e` | Explorador de archivos (Snacks explorer) |
| `<leader>ff` | Buscar archivos (Snacks picker) |
| `<leader>fg` | Buscar texto en el proyecto |
| `<leader>fb` | Buffers abiertos |
| `<leader>fh` | Ayuda |
| `<leader>fr` | Reabrir última búsqueda |
| `<leader>fR` | Archivos recientes |
| `<leader>fP` | Buscar archivos de plugins (Telescope) |
| `;f`, `;r` | Archivos / búsqueda en vivo (Telescope) |
| `sf` | Explorador de archivos del buffer (Telescope) |
| `<leader>gb`, `<leader>go` | Git blame (ventana) / abrir en el repositorio (git.nvim) |
| `<leader>gB` | Mostrar/ocultar blame inline de la línea actual (gitsigns) |
| `<leader>mp` | Markdown: mostrar/ocultar la vista renderizada del buffer |
| `<leader>mf` | Markdown: visor flotante del buffer actual |
| `<leader>as` | Agentes: ventana flotante de estado y trabajos |
| `gd`, `gr`, `K` | Definición, referencias, documentación (LSP) |
| `<leader>rn` | Renombrar símbolo |
| `<leader>ca` | Acciones de código |
| `<leader>lf` | Formatear buffer |
| `[d`, `]d` | Diagnóstico anterior/siguiente |
| `<C-h/j/k/l>` | Navegar entre ventanas (normal y terminal) |
| `<Tab>`, `<S-Tab>` | Navegar entre paneles con el modo agentes activo |
| `<leader>aa` / `:Agents` | Alternar paneles de agentes (editor 1/2 + 2 agentes 1/4) |
| `:AgentsClose` | Cerrar los paneles de agentes |
| `q` (en modo normal del terminal) | Cerrar ese panel de agente |

## 🤖 Paneles de agentes IA

`:Agents` (o `<leader>aa`) divide la pantalla en dos mitades: a la izquierda el
editor ocupa 1/2 del ancho y toda la altura; la mitad derecha se divide
horizontalmente en dos agentes apilados (uno arriba y otro abajo), cada uno
1/4 de la pantalla. Al redimensionar Neovim se mantienen las proporciones.
Puedes abrir `<leader>as` (`:AgentsStatus`) para ver en una ventana flotante
los paneles locales, las sesiones de Claude Code (`~/.claude/sessions`) y los
trabajos en segundo plano (`~/.claude/jobs`), con su estado y detalles.

Volver a pulsar `<leader>aa` cierra los paneles y termina sus procesos. Para
moverse desde un panel de agente: `<C-h/j/k/l>` o, mientras el modo agentes
está activo, `<Tab>` / `<S-Tab>` para recorrer editor, agente superior y agente
inferior. Para escribir en el agente, `<C-\><C-n>` sale al modo normal y `i`
vuelve al terminal.

Los agentes se eligen en `lua/config/agents.lua`:

```lua
M.by_host = {
  ["simon"] = { "claude", "claude" },        -- esta máquina de trabajo
  -- ["MacBook-de-Simon.local"] = { "pi", "opencode" }, -- MacBook personal
}
M.by_os = {
  Linux = { "claude", "claude" },
  Darwin = { "pi", "opencode" },
}
```

Orden de precedencia: `NVIM_AGENTS="pi,opencode" nvim` > hostname (`hostname`
en la máquina) > sistema operativo (`Darwin` = macOS) > `M.default`. El primer
agente va en el panel superior derecho y el segundo en el inferior derecho; si
solo hay uno se repite. Cada entrada puede ser un comando en el `PATH` (`"claude"`) o una lista
con argumentos (`{ "pi", "--model", "..." }`). En macOS necesitas tener `pi` y
`opencode` instalados y accesibles en el `PATH`.

## 🎨 Temas

- En Omarchy, `lua/plugins/theme.lua` es un enlace al `neovim.lua` del tema
  activo. `lua/config/theme.lua` lee ese archivo (formato de especificación de
  lazy.nvim), aplica las opciones del colorscheme y su `colorscheme`, y lo
  vigila cada segundo para recargar al cambiar de tema.
- En macOS ese enlace no existe: se usa `tokyonight-night`. Para elegir otro,
  crea `lua/plugins/theme.lua` con el formato que devuelve un `neovim.lua` de
  Omarchy (por ejemplo el de `/usr/share/omarchy/themes/catppuccin/neovim.lua`).
- Si quieres desactivar la recarga automática: `vim.g.omarchy_theme_hotreload = false`.
- Los colores de `transparency.lua` se reaplican en cada `ColorScheme`.

## 🗂️ Estructura

```
init.lua                     opciones, plugins, keymaps, tema
lua/config/options.lua       opciones de editor y portapapeles
lua/config/plugins.lua       mini.deps + lista de plugins (Snacks, LSP, Treesitter...)
lua/config/keymaps.lua       atajos (incluidos LSP)
lua/config/theme.lua         carga y recarga de temas (Omarchy / fallback)
lua/config/agents.lua        agentes por máquina / SO / NVIM_AGENTS
lua/config/agent_panels.lua  layout editor 1/2 + dos agentes 1/4 horizontales
lua/config/agent_status.lua  ventana flotante de estado de agentes y trabajos
lua/config/markdown_viewer.lua  visor flotante de Markdown
lua/config/remote_clipboard.lua  portapapeles para tmux/SSH/herdr (Omarchy)
lua/plugins/theme.lua        enlace al tema activo de Omarchy
plugin/after/transparency.lua    fondos transparentes
```

## 📝 Notas

- No uses `omarchy-nvim-refresh` ni `omarchy reinstall configs`: restaurarían
  la configuración LazyVim de Omarchy y borrarían esta.
- La configuración anterior de LazyVim está respaldada en
  `~/.config/nvim.lazyvim-backup-<fecha>`.
- `mini.deps` está congelado desde Neovim 0.12 (sigue funcionando y recibe
  correcciones críticas); Neovim 0.12 trae `vim.pack` como gestor nativo si
  algún día quieres migrar sin dependencias.

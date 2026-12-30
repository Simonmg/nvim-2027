# AGENTS.md — Contexto y reglas para trabajar en esta config de Neovim

Este repositorio es la configuración personal de Neovim de Simon. Está pensado
para trabajar en **Linux (Omarchy)** y **macOS**, y gestiona los plugins con
**mini.deps**, no con LazyVim ni lazy.nvim.

- Repo público: `https://github.com/Simonmg/nvim-2027`
- Rama principal: `main`
- Remoto: `origin https://github.com/Simonmg/nvim-2027.git`
- Este directorio es `~/.config/nvim`.

## Reglas principales para agentes

1. **Responde en español**, claro y conciso.
2. **No hagas commit ni push salvo que el usuario lo pida explícitamente**
   ("comitea", "sube", "push", etc.). Antes de commitear, valida los cambios.
3. **No toques la configuración global de Git ni la cuenta activa de `gh`**.
   Este repo tiene identidad y credenciales locales propias (ver sección Git).
4. **No uses lazy.nvim ni sintaxis de specs de lazy/LazyVim**. La config usa
   `mini.deps`: `MiniDeps.add(...)`, `MiniDeps.now(...)` y `depends`/`hooks`.
5. **No ejecutes `omarchy-nvim-refresh` ni `omarchy reinstall configs`**:
   restaurarían la config LazyVim de Omarchy y borrarían esta configuración.
6. **Mantén la portabilidad Linux/macOS**. No añadas rutas específicas de una
   máquina salvo el soporte opcional de temas de Omarchy, que debe degradar
   correctamente cuando `~/.local/state/omarchy/current` no existe.
7. **No hardcodees colores** en módulos nuevos. Usa `link` a grupos del tema
   (`Title`, `Comment`, `Diagnostic*`, etc.) con `default = true` cuando definas
   highlights propios.
8. **Comentarios, notificaciones, descripciones y README en español**.
9. **Mantén el README actualizado** cuando añadas o cambies plugins, comandos o
   atajos visibles para el usuario. El README es la documentación de usuario.
   No sustituyas el logo por ASCII en bloque de código: el usuario pidió que
   esté centrado y que no se pueda copiar como texto; es `assets/ascii-logo.png`.
10. **No expongas tokens, contraseñas ni secretos** en respuestas, commits o
    archivos del repo.

## Cómo está organizada la config

```
init.lua                        opciones, plugins, keymaps y setup de módulos
lua/config/options.lua          opciones de editor y portapapeles
lua/config/plugins.lua          mini.deps + plugins, Treesitter, LSP, Snacks, Telescope...
lua/config/keymaps.lua          atajos globales y LSP
lua/config/theme.lua            carga y hot-reload de temas Omarchy / fallback macOS
lua/config/agents.lua           agentes por host/SO/NVIM_AGENTS
lua/config/agent_panels.lua     layout editor 1/2 + dos agentes 1/4 + navegación Tab
lua/config/agent_status.lua     ventana flotante de estado de agentes y trabajos
lua/config/markdown_viewer.lua  visor flotante de Markdown
lua/config/remote_clipboard.lua portapapeles tmux/SSH/herdr/Omarchy
lua/plugins/theme.lua           symlink al neovim.lua del tema activo de Omarchy
plugin/after/transparency.lua   transparencia de fondos
assets/ascii-logo.png           logo ASCII del README (imagen)
```

`init.lua` hace, en orden:

```lua
require("config.options")
require("config.plugins")
require("config.keymaps")
require("config.agent_panels").setup()
require("config.agent_status").setup()
require("config.markdown_viewer").setup()
require("config.theme").setup()
```

### Patrón para añadir plugins

Los plugins se añaden en `lua/config/plugins.lua` con `mini.deps`:

```lua
now(function()
  add("autor/plugin.nvim")
  require("plugin").setup({ ... })
end)
```

- Los plugins se instalan en `stdpath("data")/site/pack/deps`.
- Usa `depends` para dependencias y `hooks.post_install`/`post_checkout` para
  compilaciones nativas. Ejemplo actual: `telescope-fzf-native.nvim` ejecuta
  `make` en ambos hooks.
- No hay lazy-loading por eventos como en LazyVim; `mini.deps` añade el plugin
  a `runtimepath` al inicio.
- Si un plugin necesita módulos extra, añádelos a `depends` (por ejemplo
  Telescope necesita `nvim-lua/plenary.nvim`).
- Tras añadir un plugin, ejecuta `nvim --headless "+qa" 2>&1` para comprobar
  instalación y carga sin errores.

### Estilo Lua

- `stylua.toml`: 2 espacios, ancho de columna 120.
- Módulos con tabla local `M`, funciones `M.setup()`, `M.open()`, etc.
- Usa `vim.api.nvim_create_user_command("Nombre", ...)` para comandos y
  `vim.keymap.set` con `desc` en español.
- Los keymaps globales van en `lua/config/keymaps.lua`; los atajos propios de un
  buffer (flotantes, terminales) se definen con `buffer = ...`.
- En módulos con estado global (flotantes/timers), limpia timers y autocmds en
  `BufWipeout`/cierre para evitar fugas.

## Funcionalidades actuales

- **mini.nvim**: `mini.icons`, `mini.pairs`, `mini.ai`, `mini.comment`,
  `mini.surround`, `mini.hipatterns`.
- **mini.hipatterns**: highlighter de colores `hsl()` con conversión propia
  `hsl_to_hex` (no depende de colorschemes).
- **Snacks**: dashboard (cabecera ASCII, accesos), picker, explorer,
  notificaciones e input. En el dashboard `:` abre `:Telescope commands`.
  El dashboard es la pantalla principal; sus `keys` están en
  `lua/config/plugins.lua`.
- **Telescope**: `telescope.nvim` + `plenary.nvim` +
  `telescope-fzf-native.nvim` (compilado con `make`) +
  `telescope-file-browser.nvim`. Atajos: `<leader>fP`, `;f`, `;r`, `\\`, `;t`,
  `;;`, `;e`, `;s`, `sf` (este último sobrescribe el `sf` de
  `mini.surround`).
- **Git**: `git.nvim` (`<leader>gb` blame en ventana, `<leader>go` browse) y
  `gitsigns.nvim` (blame inline de la línea actual, `<leader>gB` lo alterna).
- **Markdown**: `render-markdown.nvim`; `<leader>mp` alterna render del buffer;
  `<leader>mf` / `:MarkdownFloat [archivo]` abre visor flotante.
- **LSP**: Mason + mason-lspconfig + nvim-lspconfig; servidores `bashls`,
  `intelephense`, `jsonls`, `lua_ls`, `pyright`, `vtsls`, `yamlls`, y `sqls`
  fuera de Mason (solo requiere estar en `PATH`).
- **Treesitter**: en Neovim >= 0.12 usa rama `main` y `nvim-treesitter` nuevo;
  en 0.11 usa `master` y `nvim-treesitter.configs`.
- **Temas**: colorschemes de Omarchy instalados completos; `theme.lua` lee el
  symlink `lua/plugins/theme.lua` con formato de spec lazy, aplica `opts` y
  `colorscheme`, y recarga cada segundo al cambiar de tema. En macOS/fallback
  usa `tokyonight-night`.
- **Portapapeles**: macOS usa `pbcopy`/`pbpaste` con `clipboard=unnamedplus`;
  Linux/Omarchy usa el proveedor remoto cuando procede.

## Markdown flotante (`lua/config/markdown_viewer.lua`)

- `:MarkdownFloat` sin argumento alterna el visor del buffer Markdown actual.
- `:MarkdownFloat ruta.md` abre un archivo concreto.
- Crea un buffer scratch `nofile` con copia del contenido, lo abre en ventana
  flotante centrada (90% x 82%) y usa `render-markdown.nvim` con
  `rm.render({ buf = ..., win = ..., force = true })`.
- `q` / `<Esc>` cierran; `r` recarga.
- Si la fuente es un buffer, sincroniza cambios con `TextChanged`/`TextChangedI`.
- Si la fuente es un archivo, comprueba `mtime` en `FocusGained` y recarga.
- El float usa `winhighlight = "Normal:NormalFloat,FloatBorder:FloatBorder,FloatTitle:Title"`.
- Al cerrar se limpia el augroup `MarkdownFloat` y el estado.

## Paneles de agentes (`lua/config/agent_panels.lua`)

- `:Agents` / `<leader>aa` alterna layout: editor 1/2 izquierda, dos agentes
  apilados 1/4 cada uno a la derecha.
- Agentes configurables en `lua/config/agents.lua` por hostname, SO o
  `NVIM_AGENTS="pi,opencode"`. El primer agente va arriba y el segundo abajo.
- Cada panel es un terminal nativo (`termopen`), con `vim.w[win].agent_panel`.
- En modo terminal-normal, `q` cierra el panel actual.
- Navegación con `<C-h/j/k/l>` en normal y terminal.
- Mientras el modo agentes está activo, `<Tab>` y `<S-Tab>` recorren
  editor → agente superior → agente inferior (y al revés). Los keymaps se
  instalan al abrir y se eliminan al cerrar; fuera del modo agentes se hace
  `nvim_feedkeys` con la tecla original para no bloquear Tab.
- `M.status()` devuelve `{ active, editor_buf, panels = { { slot, label, pid,
  alive, buf } } }` para la ventana de estado.
- Al redimensionar (`VimResized`) se reaplican proporciones solo si hay
  exactamente 3 ventanas en la pestaña.

## Estado de agentes y trabajos (`lua/config/agent_status.lua`)

- `:AgentsStatus` / `<leader>as` abre/cierra una ventana flotante centrada
  (78% x 78%).
- Se refresca automáticamente cada 2 segundos; `r` refresca y `q`/`<Esc>` cierran.
- Muestra:
  1. Paneles locales abiertos (`agent_panels.status()`), estado y PID.
  2. Sesiones de Claude Code leídas de `~/.claude/sessions/*.json`
     (nombre, estado, cwd, PID, tmux, antigüedad).
  3. Trabajos en segundo plano de `~/.claude/jobs/*/state.json`
     (nombre, estado, detalle, necesidades, tareas en curso/cola, procesos
     `fan`, intención, cwd).
- Si `~/.claude` no existe o no hay datos, muestra mensajes vacíos sin fallar.
- Highlights propios con `default = true`: `AgentStatusSection`,
  `AgentStatusMuted`, `AgentStatusInfo`, `AgentStatusOk`, `AgentStatusWarn`,
  `AgentStatusError`, enlazados a grupos del tema.
- El timer se limpia en `BufWipeout`/cierre.

## Atajos y comandos importantes

| Atajo / comando | Acción |
|---|---|
| `<leader>e` | Explorador Snacks |
| `<leader>ff` / `<leader>fg` / `<leader>fb` / `<leader>fh` / `<leader>fr` / `<leader>fR` | Pickers Snacks |
| `<leader>fP` | Buscar archivos de plugins en `site/pack/deps` (Telescope) |
| `;f`, `;r`, `;t`, `;;`, `;e`, `;s`, `sf`, `\\` | Pickers Telescope |
| `:` en dashboard | Todos los comandos (`:Telescope commands`) |
| `<leader>gb` / `<leader>go` | Git blame ventana / browse (`git.nvim`) |
| `<leader>gB` | Toggle blame inline (`gitsigns`) |
| `<leader>mp` | Toggle render Markdown |
| `<leader>mf` / `:MarkdownFloat [file]` | Visor flotante Markdown |
| `<leader>aa` / `:Agents` / `:AgentsClose` | Paneles de agentes |
| `<leader>as` / `:AgentsStatus` | Estado flotante de agentes y trabajos |
| `<Tab>` / `<S-Tab>` | Navegar paneles solo con modo agentes activo |
| `:DepsUpdate`, `:DepsClean`, `:DepsSnapSave`, `:DepsSnapLoad` | mini.deps |

`leader = Espacio`, `maplocalleader = "\\"`. Otros atajos LSP están en
`lua/config/keymaps.lua` y se aplican en `LspAttach`.

## Git, cuentas y publicación

Este repo pertenece a la cuenta personal `Simonmg`, pero la máquina trabaja
también con la cuenta empresarial `SimonmgClaro`.

Configuración local de este repo (está en `.git/config`, no se commitea):

```ini
[user]
    name = Simon Malave
    email = semg20@gmail.com
[remote "origin"]
    url = https://github.com/Simonmg/nvim-2027.git
[credential "https://github.com"]
    username = Simonmg
    helper =
    helper = !f() { if [ "$1" = get ]; then printf "username=Simonmg\npassword=%s\n" "$(gh auth token --hostname github.com --user Simonmg)"; fi; }; f
```

Configuración global (no tocar): identidad empresarial
`Simon Malave <smalave@claroinsurance.com>` y `gh` con cuenta activa
`SimonmgClaro`. Ambas cuentas `Simonmg` y `SimonmgClaro` están autenticadas en
`gh`; el helper local de este repo usa el token de `Simonmg` para que el push
funcione sin cambiar la cuenta activa empresarial.

Comandos típicos:

```sh
git status -sb
git add <archivos>
git commit -m "Mensaje conciso en inglés"
GIT_TERMINAL_PROMPT=0 git push
```

- Antes de commitear: probar arranque headless y revisar `git diff`.
- Los commits de este repo usan la identidad personal local (`semg20@gmail.com`).
- Si se reescribe historial, hacerlo solo antes de publicar o con permiso del
  usuario; el repo remoto es público.
- Si se necesita reautenticar la cuenta personal en otra máquina:
  `gh auth login --hostname github.com --git-protocol https --web` con
  `Simonmg`; después `gh auth switch --user SimonmgClaro` para dejar la
  empresarial como activa por defecto.

## Validación y pruebas

No hay suite de tests. Validaciones usadas en este proyecto:

```sh
# Arranque completo sin errores (también instala plugins nuevos si faltan)
nvim --headless "+qa" 2>&1

# Formato (si stylua está instalado)
stylua --check lua/config/*.lua init.lua

# Prueba rápida de un módulo Lua
nvim --headless "+lua require('config.markdown_viewer').toggle()" +qa 2>&1
```

Para probar paneles de agentes sin lanzar agentes reales:

```sh
NVIM_AGENTS="sleep 30,sleep 30" timeout 15 nvim --headless \
  +'lua require("config.agent_panels").open(); vim.wait(200); require("config.agent_status").open()' +qa 2>&1
```

- `render-markdown` tiene debounce de 100 ms; al probar el visor en headless
  espera ~200-500 ms antes de comprobar extmarks.
- El editor usa `vim.uv` (Neovim moderno); no añadas APIs de versiones muy
  antiguas.
- Evita dejar procesos `sleep`/terminales de prueba colgados.

## Trampas conocidas / decisiones tomadas

- `<leader>fP` ya no usa `require("lazy.core.config")`; busca en
  `vim.fn.stdpath("data") .. "/site/pack/deps"`.
- `sf` está mapeado a Telescope file browser y pisa el `sf` por defecto de
  `mini.surround`; es intencional.
- `telescope.nvim` actual recomienda Neovim >= 0.11.7, aunque `init.lua`
  declara compatibilidad >= 0.11.3 (en 0.11 usa treesitter `master`).
- El logo del README es una imagen PNG (no bloque de código) porque el usuario
  pidió centrarlo y que no fuera copiable como texto.
- `lua/plugins/theme.lua` es un symlink gestionado por Omarchy; no lo conviertas
  en archivo normal sin motivo.
- `plugin/after/transparency.lua` se reaplica en cada `ColorScheme`; si tocas
  temas, mantén ese comportamiento.
- `vim.g.autoformat = false` y preferencias LazyVim heredadas se conservan en
  `options.lua`.

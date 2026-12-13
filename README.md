# BlendendPalette

Curated color palettes for Elixir applications and `blendend` 2D rendering canvases.

`BlendendPalette` provides access to named color palettes grouped by family (`source`).
---

## Features

- **Curated Multi-Source Collections:** Includes palettes merged from Chromotome, D3, R color packages, and artistic collections, organized cleanly by `source` and `name`.

---

## Installation

Add `blendend_palette` to your list of dependencies in `mix.exs`:

```elixir
def deps do
  [
   {:blendend_palette, github: "narslan/blendend_palette"}
  ]
end
```

---

## Usage

Every palette is returned as a `%BlendendPalette{}` struct:

```elixir
%BlendendPalette{
  name: "cako1",
  source: "cako",
  colors: ["#000000", "#d55a3a", "#2a5c8a", "#7e7d14", "#dbdac9"],
  stroke: "#000000",
  background: "#f4e9d5"
}
```

| Field         | Type                | Description                                                              |
| :------------ | :------------------ | :----------------------------------------------------------------------- |
| `:name`       | `String.t()`        | Unique palette name within its source                                    |
| `:source`     | `String.t()`        | Family or origin of the palette (e.g., `"chromotome"`, `"d3"`, `"cako"`) |
| `:colors`     | `[String.t()]`      | Ordered list of hex color strings                                        |
| `:stroke`     | `String.t() \| nil` | Optional foreground/stroke hex color                                     |
| `:background` | `String.t() \| nil` | Optional canvas background hex color                                     |

---

## Usage

### Querying Palettes

```elixir
# Fetch by source and name
{:ok, palette} = BlendendPalette.fetch("cako", "cako1")

# Fetch using a "source:name" qualified string
{:ok, palette} = BlendendPalette.fetch("chromotome:system.#01")

# Raising variants
palette = BlendendPalette.fetch!("cako", "cako1")
palette = BlendendPalette.fetch!("chromotome:miradors")

# Pick a random palette
{:ok, any_palette} = BlendendPalette.random()
{:ok, d3_palette} = BlendendPalette.random("d3")
```

### Browsing Palette Sources & Building Selectors(<select/>) for Phoenix

```elixir
# List all available sources
BlendendPalette.sources()
#=> ["artists", "cako", "chromotome", "d3"]

# List all palette names in a source
BlendendPalette.names("cako")
#=> ["cako1", "cako2"]

# List all %BlendendPalette{} structs in a source
BlendendPalette.list("cako")

# Get a complete %{source => [name, ...]} index for dropdown menus
BlendendPalette.index()
#=> %{"cako" => ["cako1", "cako2"], ...}
```

---

## Adding Custom Palettes

Place JSON files inside `priv/palettes/*.json`. Each file should contain a JSON array of palette objects:

```json
[
  {
    "name": "cako1",
    "colors": ["#000000", "#d55a3a", "#2a5c8a", "#7e7d14", "#dbdac9"],
    "stroke": "#000000",
    "background": "#f4e9d5",
    "source": "cako"
  }
]
```

---

## Embedding into Phoenix:

```elixir

def mount(_params, _session, socket) do
  palette_index = BlendendPalette.index()
  sources = Map.keys(palette_index) |> Enum.sort()
  default_source = List.first(sources)
  default_names = Map.get(palette_index, default_source, [])
  default_name = List.first(default_names)
  {:ok, active_palette} = BlendendPalette.fetch(default_source, default_name)

  {:ok,
   assign(socket,
     palette_index: palette_index,
     sources: sources,
     selected_source: default_source,
     available_names: default_names,
     active_palette: active_palette
   )}
end

def handle_event("select_source", %{"source" => source}, socket) do
  names = Map.get(socket.assigns.palette_index, source, [])
  first_name = List.first(names)
  {:ok, palette} = BlendendPalette.fetch(source, first_name)

  {:noreply,
   assign(socket,
     selected_source: source,
     available_names: names,
     active_palette: palette
   )}
end

def handle_event("select_palette", %{"name" => name}, socket) do
  {:ok, palette} = BlendendPalette.fetch(socket.assigns.selected_source, name)
  {:noreply, assign(socket, active_palette: palette)}
end

```

## Credits

- [Chromotome Palettes](https://github.com/kgolid/chromotome) is distributed under MIT License.
- Some palettes are imported from (https://github.com/BlakeRMills/MetBrewer) and d3.js.

## License

MIT

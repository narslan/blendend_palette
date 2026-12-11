# BlendendPalette

Curated color palettes for Elixir applications and `blendend` 2D rendering canvases.

`BlendendPalette` provides fast, concurrent, read-only access to named color palettes grouped by family (`source`), backed by an in-memory ETS cache loaded from JSON files at application startup. Each palette bundles an ordered list of hex colors alongside optional `stroke` and `background` colors so charts, UI elements, and generative sketches share consistent visual harmony.

---

## Features

* **Fast Concurrent Reads:** Populates a public ETS table (`read_concurrency: true`) at boot, allowing LiveView processes and rendering workers to query palettes without GenServer message bottlenecks.
* **Curated Multi-Source Collections:** Includes palettes merged from Chromotome, D3, R color packages, and artistic collections, organized cleanly by `source` and `name`.
* **Consistent Terminology:** Standardizes strictly on `palette`, `source`, and `name` across structs, function signatures, and lookup helpers.
* **Safe Qualified Lookups:** Supports `"source:name"` qualified strings alongside `{source, name}` pairs, safely handling palette names that contain dots (such as `"chromotome:system.#01"`).

---

## Installation

Add `blendend_palette` to your list of dependencies in `mix.exs`:

```elixir
def deps do
  [
    {:blendend_palette, "~> 0.1.0"}
  ]
end
```

---

## Data Structure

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

| Field | Type | Description |
| :--- | :--- | :--- |
| `:name` | `String.t()` | Unique palette name within its source |
| `:source` | `String.t()` | Family or origin of the palette (e.g., `"chromotome"`, `"d3"`, `"cako"`) |
| `:colors` | `[String.t()]` | Ordered list of hex color strings |
| `:stroke` | `String.t() \| nil` | Optional foreground/stroke hex color |
| `:background` | `String.t() \| nil` | Optional canvas background hex color |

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

# Pick a random palette (globally or scoped to a source)
{:ok, any_palette} = BlendendPalette.random()
{:ok, d3_palette} = BlendendPalette.random("d3")
```

### Browsing Sources & Building UI Selectors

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

If `"source"` is omitted from an entry, the JSON filename (without `.json`) is used as the fallback source.

---

## License

MIT

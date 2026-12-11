# BlendendPalette

Palette backend for libraries that use blendend.

## Installation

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

def deps do
  [
    {:blendend_palette, github: "narslan/blendend_palette"}
  ]
end
```

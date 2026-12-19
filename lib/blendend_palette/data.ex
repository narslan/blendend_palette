defmodule BlendendPalette.Data do
  @moduledoc false
  use GenServer

  alias BlendendPalette, as: Palette

  @table :blendend_palette_cache

  def start_link(_opts) do
    GenServer.start_link(__MODULE__, %{}, name: __MODULE__)
  end

  @impl true
  def init(state) do
    if :ets.whereis(@table) == :undefined do
      :ets.new(@table, [:set, :public, :named_table, read_concurrency: true])
    end

    :ets.delete_all_objects(@table)

    for %Palette{source: source, name: name} = palette <- load_palettes() do
      :ets.insert(@table, {{source, name}, palette})
    end

    {:ok, state}
  end

  @spec sources() :: [String.t()]
  def sources do
    :ets.match(@table, {{:"$1", :_}, :_})
    |> List.flatten()
    |> Enum.uniq()
    |> Enum.sort()
  end

  @spec names(String.t() | atom()) :: [String.t()]
  def names(source) do
    src = normalize(source)

    :ets.match(@table, {{src, :"$1"}, :_})
    |> List.flatten()
    |> Enum.sort()
  end

  @spec list(String.t() | atom()) :: [Palette.t()]
  def list(source) do
    src = normalize(source)

    :ets.match_object(@table, {{src, :_}, :_})
    |> Enum.map(fn {_key, palette} -> palette end)
    |> Enum.sort_by(& &1.name)
  end

  @spec index() :: %{String.t() => [String.t()]}
  def index do
    :ets.tab2list(@table)
    |> Enum.group_by(fn {{src, _name}, _palette} -> src end, fn {{_src, name}, _palette} ->
      name
    end)
    |> Map.new(fn {src, palette_names} -> {src, Enum.sort(palette_names)} end)
  end

  @spec fetch(String.t() | atom(), String.t() | atom()) :: {:ok, Palette.t()} | {:error, term()}
  def fetch(source, name) do
    key = {normalize(source), normalize(name)}

    case :ets.lookup(@table, key) do
      [{^key, palette}] -> {:ok, palette}
      [] -> {:error, {:not_found, key}}
    end
  end

  @spec fetch(String.t()) :: {:ok, Palette.t()} | {:error, term()}
  def fetch(qualified_name) when is_binary(qualified_name) do
    case String.split(qualified_name, ":", parts: 2) do
      [source, name] ->
        fetch(source, name)

      [name] ->
        case :ets.match_object(@table, {{:_, name}, :_}) do
          [] ->
            {:error, {:not_found, name}}

          [{_key, palette}] ->
            {:ok, palette}

          matches ->
            matching_sources =
              matches
              |> Enum.map(fn {{src, _}, _} -> src end)
              |> Enum.uniq()
              |> Enum.sort()

            {:error, {:ambiguous, name, matching_sources}}
        end
    end
  end

  @spec random(String.t() | atom() | nil) :: {:ok, Palette.t()} | {:error, :not_found}
  def random(source \\ nil) do
    candidates =
      case source do
        nil -> :ets.tab2list(@table) |> Enum.map(&elem(&1, 1))
        src -> list(src)
      end

    case candidates do
      [] -> {:error, :not_found}
      palettes -> {:ok, Enum.random(palettes)}
    end
  end

  @doc """
  Same as `random/1`, but raises on failure and returns the palette.
  """
  @spec random!(String.t() | atom() | nil) :: Palette.t()
  def random!(source \\ nil) do
    case random(source) do
      {:ok, palette} -> palette
      {:error, reason} -> raise ArgumentError, "palette not found: #{inspect(reason)}"
    end
  end

  # --- Internals ---

  defp normalize(val) when is_atom(val), do: Atom.to_string(val)
  defp normalize(val) when is_binary(val), do: val

  defp load_palettes do
    priv_dir()
    |> Path.join("palettes/*.json")
    |> Path.wildcard()
    |> Enum.flat_map(&load_file/1)
  end

  defp priv_dir do
    case :code.priv_dir(:blendend_palette) do
      {:error, _} -> Path.expand("priv", File.cwd!())
      dir -> List.to_string(dir)
    end
  end

  defp load_file(path) do
    default_source = Path.basename(path, ".json")

    with {:ok, body} <- File.read(path),
         {:ok, entries} when is_list(entries) <- JSON.decode(body) do
      Enum.flat_map(entries, &parse_entry(&1, default_source))
    else
      err ->
        IO.warn("Failed to load palette file #{path}: #{inspect(err)}")
        []
    end
  end

  defp parse_entry(%{"name" => name, "colors" => colors} = entry, default_source)
       when is_binary(name) and is_list(colors) do
    [
      %Palette{
        name: name,
        source: Map.get(entry, "source") || default_source,
        colors: colors,
        stroke: Map.get(entry, "stroke"),
        background: Map.get(entry, "background"),
        tags: parse_tags(Map.get(entry, "tags"))
      }
    ]
  end

  defp parse_entry(_invalid, _default_source), do: []

  defp parse_tags(tags) when is_list(tags) do
    tags
    |> Enum.filter(&is_binary/1)
    |> Enum.map(&(&1 |> String.trim() |> String.downcase()))
    |> Enum.reject(&(&1 == ""))
    |> Enum.uniq()
  end

  defp parse_tags(_), do: []
end

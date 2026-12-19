defmodule BlendendPalette do
  @moduledoc """
  Public API for querying curated color palettes for Blendend canvases.
  Supports `:dark` and `:light` theme tags with automatic WCAG luminance inference
  for untagged palettes.
  """

  @enforce_keys [:name, :source, :colors]
  defstruct [:name, :source, :colors, :stroke, :background, tags: []]

  @type t :: %__MODULE__{
          name: String.t(),
          source: String.t(),
          colors: [String.t()],
          stroke: String.t() | nil,
          background: String.t() | nil,
          tags: [String.t()]
        }

  alias BlendendPalette.Color
  alias BlendendPalette.Data

  @doc "Lists all available palette sources (e.g., `[\"chromotome\", \"d3\"]`)."
  @spec sources() :: [String.t()]
  defdelegate sources(), to: Data

  @doc "Lists all palette names belonging to a given source."
  @spec names(String.t() | atom()) :: [String.t()]
  defdelegate names(source), to: Data

  @doc "Lists all `%BlendendPalette{}` structs belonging to a given source."
  @spec list(String.t() | atom()) :: [t()]
  defdelegate list(source), to: Data

  @doc "Returns a map of `%{source => [palette_name, ...]}` for UI dropdowns."
  @spec index() :: %{String.t() => [String.t()]}
  defdelegate index(), to: Data

  @doc """
  Fetches a palette by `{source, name}` or `"source:name"`.
  Avoids splitting on `.` so palette names like `"system.#01"` work safely.
  """
  @spec fetch(String.t() | atom(), String.t() | atom()) :: {:ok, t()} | {:error, term()}
  defdelegate fetch(source, name), to: Data

  @spec fetch(String.t()) :: {:ok, t()} | {:error, term()}
  defdelegate fetch(qualified_name), to: Data

  @doc "Same as `fetch/2`, but raises `ArgumentError` if not found."
  @spec fetch!(String.t() | atom(), String.t() | atom()) :: t()
  def fetch!(source, name) do
    case fetch(source, name) do
      {:ok, palette} -> palette
      {:error, reason} -> raise ArgumentError, format_error(reason)
    end
  end

  @spec fetch!(String.t()) :: t()
  def fetch!(qualified_name) do
    case fetch(qualified_name) do
      {:ok, palette} -> palette
      {:error, reason} -> raise ArgumentError, format_error(reason)
    end
  end

  @doc "Returns a random palette, optionally scoped to a specific source."
  @spec random(String.t() | atom() | nil) :: {:ok, t()} | {:error, :not_found}
  defdelegate random(source \\ nil), to: Data

  @doc "Like `random/1`, raising if none is found."
  @spec random!(String.t() | atom() | nil) :: t()
  defdelegate random!(source \\ nil), to: Data

  @doc """
  Lists all palettes matching a tag (e.g. `:dark`, `:light`, `"dark"`, `"light"`),
  optionally scoped to a specific source.
  """
  @spec by_tag(atom() | String.t(), String.t() | atom() | nil) :: [t()]
  def by_tag(tag, source \\ nil) do
    palettes =
      case source do
        nil -> Enum.flat_map(sources(), &list/1)
        src -> list(src)
      end

    Enum.filter(palettes, &has_tag?(&1, tag))
  end

  @doc """
  Returns a random palette matching `tag` (`:dark` or `:light`),
  optionally scoped to a specific source.
  """
  @spec random_by_tag(atom() | String.t(), String.t() | atom() | nil) ::
          {:ok, t()} | {:error, :not_found}
  def random_by_tag(tag, source \\ nil) do
    case by_tag(tag, source) do
      [] -> {:error, :not_found}
      matches -> {:ok, Enum.random(matches)}
    end
  end

  @doc """
  Returns `true` if the palette carries `tag`. For `:dark` and `:light`,
  explicit `"dark"` / `"light"` tags take precedence; untagged palettes fall back
  to `polarity/1`.
  """
  @spec has_tag?(t(), atom() | String.t()) :: boolean()
  def has_tag?(%__MODULE__{tags: tags} = palette, tag) when is_atom(tag) do
    tag_str = Atom.to_string(tag)
    normalized_tags = tags || []

    cond do
      tag_str in normalized_tags ->
        true

      tag in [:dark, :light] and not Enum.any?(normalized_tags, &(&1 in ["dark", "light"])) ->
        polarity(palette) == tag

      true ->
        false
    end
  end

  def has_tag?(%__MODULE__{tags: tags}, tag) when is_binary(tag) do
    tag in (tags || [])
  end

  @doc """
  Classifies a palette as `:dark` or `:light` from explicit tags first,
  falling back to WCAG relative luminance of `:background` (or `:colors`).
  """
  @spec polarity(t()) :: :dark | :light
  def polarity(%__MODULE__{tags: tags} = palette) do
    normalized_tags = tags || []

    cond do
      "dark" in normalized_tags -> :dark
      "light" in normalized_tags -> :light
      true -> infer_polarity(palette)
    end
  end

  @doc """
  Adapts a palette to match the target `:dark` or `:light` theme when its polarity differs,
  preserving its signature `:colors` while ensuring high-contrast `:background` and `:stroke`.
  """
  @spec adapt_to_theme(t(), :dark | :light) :: t()
  def adapt_to_theme(%__MODULE__{} = palette, target_theme) when target_theme in [:dark, :light] do
    if polarity(palette) == target_theme do
      palette
    else
      case target_theme do
        :dark ->
          %{
            palette
            | background: "#262320",
              stroke: "#f5f3ef",
              tags: Enum.uniq(["dark" | List.delete(palette.tags || [], "light")])
          }

        :light ->
          %{
            palette
            | background: "#faf8f5",
              stroke: "#2d3748",
              tags: Enum.uniq(["light" | List.delete(palette.tags || [], "dark")])
          }
      end
    end
  end

  @doc "Converts a list of hex strings into RGB triples `{r, g, b}`."
  @spec from_hex_list_rgb([String.t()]) :: [
          {non_neg_integer(), non_neg_integer(), non_neg_integer()}
        ]
  defdelegate from_hex_list_rgb(source), to: Color

  defp infer_polarity(%__MODULE__{background: "#" <> _ = bg}) do
    if relative_luminance(bg) < 0.45, do: :dark, else: :light
  end

  defp infer_polarity(%__MODULE__{colors: [_ | _] = colors}) do
    avg_lum =
      colors
      |> Enum.map(&relative_luminance/1)
      |> then(&(Enum.sum(&1) / length(&1)))

    if avg_lum > 0.55, do: :dark, else: :light
  end

  defp infer_polarity(_), do: :light

  defp relative_luminance("#" <> <<_::binary-size(6)>> = hex) do
    {r, g, b} = Color.hex_to_rgb(hex)

    [rs, gs, bs] =
      Enum.map([r, g, b], fn channel ->
        c = channel / 255.0
        if c <= 0.03928, do: c / 12.92, else: Float.pow((c + 0.055) / 1.055, 2.4)
      end)

    0.2126 * rs + 0.7152 * gs + 0.0722 * bs
  end

  defp relative_luminance(_), do: 1.0

  defp format_error({:not_found, query}), do: "palette not found: #{inspect(query)}"

  defp format_error({:ambiguous, name, sources}),
    do: "palette #{inspect(name)} exists in multiple sources: #{Enum.join(sources, ", ")}"
end

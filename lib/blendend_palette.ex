defmodule BlendendPalette do
  @moduledoc """
  Public API for querying curated color palettes for Blendend canvases.
  """

  @enforce_keys [:name, :source, :colors]
  defstruct [:name, :source, :colors, :stroke, :background]

  @type t :: %__MODULE__{
          name: String.t(),
          source: String.t(),
          colors: [String.t()],
          stroke: String.t() | nil,
          background: String.t() | nil
        }

  alias BlendendPalette.Data
  alias BlendendPalette.Color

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

  @doc "Like random, banged version"
  @spec random(String.t() | atom() | nil) :: t()
  defdelegate random!(source \\ nil), to: Data

  defp format_error({:not_found, query}), do: "palette not found: #{inspect(query)}"

  defp format_error({:ambiguous, name, sources}),
    do: "palette #{inspect(name)} exists in multiple sources: #{Enum.join(sources, ", ")}"

  @doc "Converts a list of hex strings into RGB triples `{r, g, b}`."
  @spec from_hex_list_rgb([String.t()]) :: [
          {non_neg_integer(), non_neg_integer(), non_neg_integer()}
        ]
  defdelegate from_hex_list_rgb(source), to: Color
end

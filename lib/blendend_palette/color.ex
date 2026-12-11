defmodule BlendendPalette.Color do
  def hex_to_hsv("#" <> <<r::binary-size(2), g::binary-size(2), b::binary-size(2)>>) do
    r = String.to_integer(r, 16) / 255.0
    g = String.to_integer(g, 16) / 255.0
    b = String.to_integer(b, 16) / 255.0

    maxc = max(r, max(g, b))
    minc = min(r, min(g, b))
    delta = maxc - minc

    h =
      cond do
        delta == 0.0 -> 0.0
        maxc == r -> 60.0 * :math.fmod((g - b) / delta, 6.0)
        maxc == g -> 60.0 * ((b - r) / delta + 2.0)
        true -> 60.0 * ((r - g) / delta + 4.0)
      end
      |> normalize_hue()

    s = if maxc == 0.0, do: 0.0, else: delta / maxc
    v = maxc

    {h, s, v}
  end

  def hex_to_rgb("#" <> <<r::binary-size(2), g::binary-size(2), b::binary-size(2)>>) do
    {String.to_integer(r, 16), String.to_integer(g, 16), String.to_integer(b, 16)}
  end

  defp normalize_hue(h) when h < 0.0, do: h + 360.0
  defp normalize_hue(h), do: h

  @doc """
  Converts a list of hex strings into RGB triples `{r, g, b}`.
  """
  @spec from_hex_list_rgb([String.t()]) :: [
          {non_neg_integer(), non_neg_integer(), non_neg_integer()}
        ]
  def from_hex_list_rgb(hex_list) when is_list(hex_list) do
    Enum.map(hex_list, &hex_to_rgb/1)
  end

  # defp hex_color?(<<"#", hex::binary-size(6)>>) do
  #   String.match?(hex, ~r/^[0-9A-Fa-f]{6}$/)
  # end

  # defp hex_color?(_), do: false
end

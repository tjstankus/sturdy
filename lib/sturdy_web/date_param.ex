defmodule SturdyWeb.DateParam do
  @moduledoc """
  Reads date route params: `"date"` (ISO 8601, e.g. `2026-11-10`) and
  `"month"` (e.g. `2026-11`), defaulting to today's local date or month.
  """

  alias Sturdy.LocalTime

  @spec fetch(map()) :: {:ok, Date.t()} | :error
  def fetch(%{"date" => iso}), do: parse(iso)
  def fetch(_params), do: {:ok, LocalTime.today()}

  @doc "The first day of the `\"month\"` param's month."
  @spec fetch_month(map()) :: {:ok, Date.t()} | :error
  def fetch_month(%{"month" => iso}), do: parse(iso <> "-01")
  def fetch_month(_params), do: {:ok, Date.beginning_of_month(LocalTime.today())}

  @doc "A month as its route param, e.g. `2026-11`."
  @spec month(Date.t()) :: String.t()
  def month(%Date{} = date), do: Calendar.strftime(date, "%Y-%m")

  @doc "A short label: `Today`, `Yesterday`, `Tomorrow`, else e.g. `Sat, Nov 14`."
  @spec label(Date.t()) :: String.t()
  def label(%Date{} = date) do
    relative = %{0 => "Today", -1 => "Yesterday", 1 => "Tomorrow"}

    Map.get_lazy(relative, Date.diff(date, LocalTime.today()), fn ->
      Calendar.strftime(date, "%a, %b %-d")
    end)
  end

  defp parse(iso) do
    case Date.from_iso8601(iso) do
      {:ok, date} -> {:ok, date}
      {:error, _reason} -> :error
    end
  end
end

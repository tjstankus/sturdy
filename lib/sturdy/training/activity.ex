defmodule Sturdy.Training.Activity do
  @moduledoc """
  Which days have training on them, for browsing dates.

  A day's work follows the same rule as the day view (`Sturdy.Training.Day`):
  a completed plan belongs to its plan's date, unplanned work to the local
  date it happened.
  """

  import Ecto.Query

  alias Sturdy.LocalTime
  alias Sturdy.Repo
  alias Sturdy.Training.CompletedSet
  alias Sturdy.Training.PlannedSet

  @typedoc "`:done`: some work was completed. `:planned`: only pending plans."
  @type mark :: :done | :planned

  @doc """
  The marked days within `range`. Completed work outranks pending plans;
  days with neither (including days whose plans were all skipped) are absent.
  """
  @spec by_date(Date.Range.t()) :: %{Date.t() => mark()}
  def by_date(%Date.Range{first: first, last: last}) do
    {range_start, _} = LocalTime.day_bounds(first)
    {_, range_end} = LocalTime.day_bounds(last)

    done_plans =
      Repo.all(
        from p in PlannedSet,
          join: c in assoc(p, :completed_set),
          where: p.planned_on >= ^first and p.planned_on <= ^last,
          distinct: true,
          select: p.planned_on
      )

    unplanned =
      Repo.all(
        from c in CompletedSet,
          where: is_nil(c.planned_set_id),
          where: c.completed_at >= ^range_start and c.completed_at < ^range_end,
          select: c.completed_at
      )

    pending =
      Repo.all(
        from p in PlannedSet,
          left_join: c in assoc(p, :completed_set),
          where: p.planned_on >= ^first and p.planned_on <= ^last,
          where: p.status == :pending and is_nil(c.id),
          distinct: true,
          select: p.planned_on
      )

    done = done_plans ++ Enum.map(unplanned, &LocalTime.date_of/1)

    pending
    |> Map.new(&{&1, :planned})
    |> Map.merge(Map.new(done, &{&1, :done}))
  end

  @doc "The most recent day, on or before `date`, with completed work; nil if none."
  @spec last_workout(Date.t()) :: Date.t() | nil
  def last_workout(%Date{} = date) do
    {_, next_day_start} = LocalTime.day_bounds(date)

    done_plan =
      Repo.one(
        from p in PlannedSet,
          join: c in assoc(p, :completed_set),
          where: p.planned_on <= ^date,
          select: max(p.planned_on)
      )

    unplanned =
      Repo.one(
        from c in CompletedSet,
          where: is_nil(c.planned_set_id) and c.completed_at < ^next_day_start,
          select: max(c.completed_at)
      )

    [done_plan, unplanned && LocalTime.date_of(unplanned)]
    |> Enum.reject(&is_nil/1)
    |> Enum.max(Date, fn -> nil end)
  end
end

defmodule Sturdy.Training.ActivityTest do
  # The configured timezone is America/New_York (UTC-5 in November).
  use Sturdy.DataCase, async: true

  import Sturdy.TrainingFixtures

  alias Sturdy.Training

  @november Date.range(~D[2026-11-01], ~D[2026-11-30])

  describe "activity/1" do
    test "nothing planned or done" do
      assert Training.activity(@november) == %{}
    end

    test "pending plans mark :planned; skipped plans mark nothing" do
      planned_set_fixture(%{planned_on: ~D[2026-11-03]})
      {:ok, _} = Training.skip_planned_set(planned_set_fixture(%{planned_on: ~D[2026-11-04]}))

      assert Training.activity(@november) == %{~D[2026-11-03] => :planned}
    end

    test "completed work marks :done, outranking pending plans on the same day" do
      [first | _] = for _ <- 1..2, do: planned_set_fixture(%{planned_on: ~D[2026-11-05]})
      {:ok, _} = Training.complete_planned_set(first, ~U[2026-11-05 15:00:00Z])
      planned_set_fixture(%{planned_on: ~D[2026-11-06]})
      completed_set_fixture(%{completed_at: ~U[2026-11-06 15:00:00Z]})

      assert Training.activity(@november) == %{~D[2026-11-05] => :done, ~D[2026-11-06] => :done}
    end

    test "a completed plan counts on its planned day, whenever it was done" do
      plan = planned_set_fixture(%{planned_on: ~D[2026-11-30]})
      {:ok, _} = Training.complete_planned_set(plan, ~U[2026-12-02 15:00:00Z])

      assert Training.activity(@november) == %{~D[2026-11-30] => :done}
    end

    test "unplanned work counts on its local date" do
      # 21:00 on Nov 10 in New York; already Nov 11 in UTC.
      completed_set_fixture(%{completed_at: ~U[2026-11-11 02:00:00Z]})
      # 23:30 on Oct 31 in New York: outside November.
      completed_set_fixture(%{completed_at: ~U[2026-11-01 03:30:00Z]})

      assert Training.activity(@november) == %{~D[2026-11-10] => :done}
    end
  end

  describe "last_workout/1" do
    test "nil when nothing was ever done" do
      planned_set_fixture(%{planned_on: ~D[2026-11-03]})
      assert Training.last_workout(~D[2026-11-29]) == nil
    end

    test "the latest day with a completed plan or unplanned work" do
      plan = planned_set_fixture(%{planned_on: ~D[2026-11-12]})
      {:ok, _} = Training.complete_planned_set(plan, ~U[2026-11-20 15:00:00Z])
      completed_set_fixture(%{completed_at: ~U[2026-11-10 15:00:00Z]})

      assert Training.last_workout(~D[2026-11-29]) == ~D[2026-11-12]

      completed_set_fixture(%{completed_at: ~U[2026-11-15 15:00:00Z]})
      assert Training.last_workout(~D[2026-11-29]) == ~D[2026-11-15]
    end

    test "ignores work after the given day, by local date" do
      completed_set_fixture(%{completed_at: ~U[2026-11-10 15:00:00Z]})
      # 21:00 on Nov 15 in New York counts; Nov 16 local does not.
      completed_set_fixture(%{completed_at: ~U[2026-11-16 02:00:00Z]})
      completed_set_fixture(%{completed_at: ~U[2026-11-16 15:00:00Z]})
      plan = planned_set_fixture(%{planned_on: ~D[2026-11-20]})
      {:ok, _} = Training.complete_planned_set(plan, ~U[2026-11-14 15:00:00Z])

      assert Training.last_workout(~D[2026-11-15]) == ~D[2026-11-15]
      assert Training.last_workout(~D[2026-11-14]) == ~D[2026-11-10]
    end
  end
end

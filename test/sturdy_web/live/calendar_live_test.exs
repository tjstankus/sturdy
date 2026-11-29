defmodule SturdyWeb.CalendarLiveTest do
  use SturdyWeb.ConnCase, async: true

  import Phoenix.LiveViewTest
  import Sturdy.TrainingFixtures

  alias Sturdy.Clock
  alias Sturdy.LocalTime
  alias Sturdy.Training
  alias SturdyWeb.DateParam

  test "shows the month's days, marked by activity", %{conn: conn} do
    done = planned_set_fixture(%{planned_on: ~D[2026-11-05]})
    {:ok, _} = Training.complete_planned_set(done, ~U[2026-11-05 15:00:00Z])
    planned_set_fixture(%{planned_on: ~D[2026-11-06]})

    {:ok, view, html} = live(conn, ~p"/calendar/2026-11")

    assert html =~ "November 2026"
    assert has_element?(view, "#tab-day[aria-current=page]")
    assert has_element?(view, ~s|#day-2026-11-01[href="/days/2026-11-01"]|)
    assert has_element?(view, "#day-2026-11-30")
    refute has_element?(view, "#day-2026-10-31")
    refute has_element?(view, "#day-2026-12-01")
    assert has_element?(view, ~s|#day-2026-11-05[data-mark="done"]|)
    assert has_element?(view, ~s|#day-2026-11-06[data-mark="planned"]|)
    refute has_element?(view, "#day-2026-11-07[data-mark]")
  end

  test "weeks start on Monday, with blanks before the first", %{conn: conn} do
    # November 1, 2026 is a Sunday: six blanks, then the 1st.
    {:ok, view, _html} = live(conn, ~p"/calendar/2026-11")

    cells = view |> render() |> LazyHTML.from_document() |> LazyHTML.query("#month > *")

    assert cells |> Enum.take(7) |> Enum.map(&LazyHTML.attribute(&1, "id")) ==
             List.duplicate([], 6) ++ [["day-2026-11-01"]]
  end

  test "prev and next move a month at a time", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/calendar/2026-01")

    view |> element("#prev-month") |> render_click()
    assert_patch(view, ~p"/calendar/2025-12")
    view |> element("#next-month") |> render_click()
    view |> element("#next-month") |> render_click()
    assert_patch(view, ~p"/calendar/2026-02")

    view |> element("#this-month-link") |> render_click()
    assert_patch(view, ~p"/calendar")
    refute has_element?(view, "#this-month-link")
  end

  test "without a month, shows this month with today highlighted", %{conn: conn} do
    today = LocalTime.today()
    {:ok, view, html} = live(conn, ~p"/calendar")

    assert html =~ Calendar.strftime(today, "%B %Y")
    assert has_element?(view, ~s|#day-#{today}[aria-current="date"]|)
  end

  test "an invalid month goes back to this month", %{conn: conn} do
    assert {:error, {:live_redirect, %{to: "/calendar", flash: %{"error" => _}}}} =
             live(conn, ~p"/calendar/2026-13")
  end

  test "tapping a day opens it", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/calendar/2026-11")

    assert {:ok, _day, html} =
             view |> element("#day-2026-11-05") |> render_click() |> follow_redirect(conn)

    assert html =~ "Thursday, November 5, 2026"
  end

  test "the last workout is one tap away", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/calendar")
    refute has_element?(view, "#last-workout")

    three_days_ago = DateTime.add(Clock.utc_now(), -3, :day)
    completed_set_fixture(%{completed_at: three_days_ago})
    last = LocalTime.date_of(three_days_ago)

    {:ok, view, _html} = live(conn, ~p"/calendar/2020-01")

    assert has_element?(
             view,
             ~s|#last-workout[href="/days/#{last}"]|,
             "Last workout: #{DateParam.label(last)}"
           )
  end
end

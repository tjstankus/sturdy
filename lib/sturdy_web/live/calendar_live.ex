defmodule SturdyWeb.CalendarLive do
  @moduledoc """
  A month at a glance, for browsing to a day: each day shows whether work was
  done or only planned, and a shortcut opens the last day with completed work.
  """

  use SturdyWeb, :live_view

  alias Sturdy.LocalTime
  alias Sturdy.Training
  alias SturdyWeb.DateParam

  @weekdays ~w(Mo Tu We Th Fr Sa Su)

  # How each activity mark looks under the day's number; unmarked days keep
  # the space so rows line up.
  @mark_styles %{done: "bg-primary", planned: "border border-primary", nil: "invisible"}

  @impl true
  def mount(_params, _session, socket) do
    today = LocalTime.today()

    {:ok,
     assign(socket,
       today: today,
       last_workout: Training.last_workout(today),
       weekdays: @weekdays,
       mark_styles: @mark_styles
     )}
  end

  @impl true
  def handle_params(params, _uri, socket) do
    case DateParam.fetch_month(params) do
      {:ok, month} ->
        {:noreply, show_month(socket, month)}

      :error ->
        {:noreply,
         socket |> put_flash(:error, "That isn't a month.") |> push_navigate(to: ~p"/calendar")}
    end
  end

  defp show_month(socket, month) do
    # Whole weeks, Monday first; days outside the month render as blanks.
    grid =
      Date.range(
        Date.beginning_of_week(month, :monday),
        month |> Date.end_of_month() |> Date.end_of_week(:monday)
      )

    assign(socket,
      month: month,
      page_title: Calendar.strftime(month, "%B %Y"),
      days: Enum.to_list(grid),
      marks: Training.activity(grid)
    )
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} title={@page_title} tab={:day}>
      <:actions>
        <.link
          id="prev-month"
          patch={~p"/calendar/#{DateParam.month(Date.shift(@month, month: -1))}"}
          class="rounded-full p-2 active:bg-base-200"
          aria-label="Previous month"
        >
          <.icon name="hero-chevron-left" class="size-6" />
        </.link>
        <.link
          id="next-month"
          patch={~p"/calendar/#{DateParam.month(Date.shift(@month, month: 1))}"}
          class="rounded-full p-2 active:bg-base-200"
          aria-label="Next month"
        >
          <.icon name="hero-chevron-right" class="size-6" />
        </.link>
      </:actions>

      <p :if={@month != Date.beginning_of_month(@today)} class="mb-3 text-sm">
        <.link id="this-month-link" patch={~p"/calendar"} class="link link-primary">
          Go to this month
        </.link>
      </p>

      <div class="rounded-box bg-base-100 p-3 shadow-sm">
        <div class="grid grid-cols-7 pb-2 text-center text-xs text-base-content/60">
          <span :for={weekday <- @weekdays}>{weekday}</span>
        </div>
        <div id="month" class="grid grid-cols-7 gap-1">
          <%= for date <- @days do %>
            <span :if={date.month != @month.month} />
            <.link
              :if={date.month == @month.month}
              id={"day-#{date}"}
              navigate={~p"/days/#{date}"}
              data-date={date}
              data-mark={@marks[date]}
              aria-current={date == @today && "date"}
              class={[
                "flex flex-col items-center gap-1 rounded-field py-2 active:bg-base-200",
                date == @today && "ring-2 ring-primary font-semibold"
              ]}
            >
              <span class="text-sm">{date.day}</span>
              <span class={["size-1.5 rounded-full", @mark_styles[@marks[date]]]} />
            </.link>
          <% end %>
        </div>
      </div>

      <p class="mt-3 flex justify-center gap-4 text-xs text-base-content/60">
        <span class="flex items-center gap-1">
          <span class={["size-1.5 rounded-full", @mark_styles.done]} /> done work
        </span>
        <span class="flex items-center gap-1">
          <span class={["size-1.5 rounded-full", @mark_styles.planned]} /> only planned
        </span>
      </p>

      <.link
        :if={@last_workout}
        id="last-workout"
        navigate={~p"/days/#{@last_workout}"}
        class="btn btn-primary btn-block mt-6"
      >
        <.icon name="hero-arrow-uturn-left" class="size-5" />
        Last workout: {DateParam.label(@last_workout)}
      </.link>
    </Layouts.app>
    """
  end
end

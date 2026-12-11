defmodule HandsUpWeb.PresenterLiveTest do
  use HandsUpWeb.ConnCase, async: true

  import Phoenix.LiveViewTest

  alias HandsUp.Events

  setup do
    {:ok, event} = Events.create_event(%{"title" => "Intro to LiveView"})
    %{event: event}
  end

  test "shows the audience join details and empty states", %{conn: conn, event: event} do
    {:ok, view, _html} = live(conn, ~p"/e/#{event.code}/present")
    {first, second} = String.split_at(event.code, 3)

    assert has_element?(view, "#event-title", event.title)
    assert has_element?(view, "#event-code", first <> " " <> second)
    assert has_element?(view, "#event-join-url", url(~p"/e/#{event.code}"))
    assert has_element?(view, "#presenter-questions-empty", "No questions yet")
    assert has_element?(view, "#presenter-poll-empty", "No active poll")
    assert has_element?(view, "#presenter-online", "0 online")
  end

  test "counts only audience connections to the same event", %{conn: conn, event: event} do
    {:ok, other_event} = Events.create_event(%{"title" => "Another meetup"})
    {:ok, _audience, _html} = live(conn, ~p"/e/#{event.code}")
    {:ok, _other_audience, _html} = live(conn, ~p"/e/#{other_event.code}")
    {:ok, presenter, _html} = live(conn, ~p"/e/#{event.code}/present")

    assert has_element?(presenter, "#presenter-online", "1 online")
  end
end

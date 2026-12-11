defmodule HandsUpWeb.EventLive do
  use HandsUpWeb, :live_view

  alias HandsUp.Events
  alias HandsUpWeb.Presence
  alias Phoenix.PubSub
  alias Phoenix.Socket.Broadcast

  @impl true
  def mount(%{"code" => code}, _session, socket) do
    case Events.get_event_by_code(code) do
      nil ->
        {:ok,
         socket
         |> put_flash(:error, "No event found with code #{String.upcase(code)}")
         |> push_navigate(to: ~p"/")}

      event ->
        {:ok,
         socket
         |> assign(:page_title, event.title)
         |> assign(:event, event)
         |> connect_to_event("event:#{event.code}:audience")}
    end
  end

  defp connect_to_event(%{assigns: %{live_action: :audience}} = socket, topic) do
    if connected?(socket) do
      {:ok, _ref} = Presence.track(self(), topic, socket.id, %{})
    end

    socket
  end

  defp connect_to_event(%{assigns: %{live_action: :present}} = socket, topic) do
    if connected?(socket), do: :ok = PubSub.subscribe(HandsUp.PubSub, topic)

    socket
    |> assign(:presence_topic, topic)
    |> assign_online_count(topic)
  end

  @impl true
  def handle_info(
        %Broadcast{event: "presence_diff", topic: topic},
        %{assigns: %{presence_topic: topic}} = socket
      ) do
    {:noreply, assign_online_count(socket, topic)}
  end

  defp assign_online_count(socket, topic) do
    assign(socket, :online_count, map_size(Presence.list(topic)))
  end

  @impl true
  def render(%{live_action: :audience} = assigns) do
    ~H"""
    <Layouts.app flash={@flash} view={:audience}>
      <div id="event" class="space-y-4 sm:space-y-5">
        <h1
          id="event-title"
          class="pb-2 text-4xl leading-[1.04] font-bold tracking-[-0.055em] [overflow-wrap:anywhere] sm:text-5xl"
        >
          {@event.title}
        </h1>

        <.empty_panel
          id="event-questions"
          title="Top questions"
          icon="hero-chat-bubble-left-right"
          message="No questions yet"
        />
        <.empty_panel
          id="event-poll"
          title="Live poll"
          icon="hero-chart-bar"
          message="No active poll"
        />

        <footer class="flex flex-wrap items-center justify-between gap-3 border-t border-(--color-outline) py-4">
          <div>
            <p class="text-sm text-(color:--color-muted)">Event code</p>
            <p id="event-code" class="font-mono text-xl font-bold tracking-wide text-primary">
              {display_code(@event.code)}
            </p>
          </div>
          <.button
            id="presenter-link"
            navigate={~p"/e/#{@event.code}/present"}
            class="action-button border border-(--color-outline) bg-base-200 hover:bg-primary/12"
          >
            <.icon name="hero-presentation-chart-line" class="size-5" /> Presenter view
          </.button>
        </footer>
      </div>
    </Layouts.app>
    """
  end

  def render(%{live_action: :present} = assigns) do
    ~H"""
    <Layouts.app flash={@flash} view={:presenter}>
      <div id="presenter" class="flex flex-1 flex-col gap-5 xl:gap-7">
        <header class="grid items-center gap-5 lg:grid-cols-[minmax(0,1fr)_minmax(20rem,30%)] xl:gap-10">
          <h1
            id="event-title"
            class="text-[clamp(2.5rem,5.1vw,6.5rem)] leading-[0.99] font-bold tracking-[-0.065em] [overflow-wrap:anywhere]"
          >
            {@event.title}
          </h1>
          <section
            id="presenter-join"
            aria-labelledby="presenter-join-title"
            class="w-full rounded-(--radius-box) bg-primary p-5 text-center text-primary-content sm:p-7"
          >
            <h2
              id="presenter-join-title"
              class="text-sm font-bold tracking-widest uppercase xl:text-xl"
            >
              Join with code
            </h2>
            <p
              id="event-code"
              class="mt-2 font-mono text-[clamp(2.6rem,5.2vw,6.25rem)] leading-none font-extrabold tracking-[-0.065em] whitespace-nowrap"
              aria-label={"Join code: " <> Enum.join(String.graphemes(@event.code), " ")}
            >
              {display_code(@event.code)}
            </p>
            <p
              id="event-join-url"
              class="mt-3 border-t border-primary-content/25 pt-2 text-base font-semibold [overflow-wrap:anywhere] xl:text-2xl"
            >
              {url(~p"/e/#{@event.code}")}
            </p>
          </section>
        </header>

        <div class="grid flex-1 gap-4 lg:grid-cols-[1.3fr_1fr] xl:gap-6">
          <.empty_panel
            id="presenter-questions"
            title="Top questions"
            icon="hero-chat-bubble-left-right"
            message="No questions yet"
            presenter
          />
          <.empty_panel
            id="presenter-poll"
            title="Live poll"
            icon="hero-chart-bar"
            message="No active poll"
            presenter
          />
        </div>

        <footer class="flex items-center">
          <p
            id="presenter-online"
            class="flex items-center gap-2.5 text-lg font-semibold text-primary xl:text-2xl"
          >
            <span aria-hidden="true" class="size-2.5 rounded-full bg-current"></span>
            <span><span class="tabular-nums">{@online_count}</span> online</span>
          </p>
        </footer>
      </div>
    </Layouts.app>
    """
  end

  attr :id, :string, required: true
  attr :title, :string, required: true
  attr :icon, :string, required: true
  attr :message, :string, required: true
  attr :presenter, :boolean, default: false

  defp empty_panel(assigns) do
    ~H"""
    <section
      id={@id}
      aria-labelledby={@id <> "-title"}
      class={["app-panel flex flex-col gap-3 p-4 sm:p-5", @presenter && "xl:gap-5 xl:p-7"]}
    >
      <h2
        id={@id <> "-title"}
        class={["text-lg font-bold tracking-tight", @presenter && "sm:text-2xl xl:text-4xl"]}
      >
        {@title}
      </h2>
      <div
        id={@id <> "-empty"}
        class={[
          "flex min-h-20 flex-1 items-center gap-3 rounded-xl border border-dashed border-(--color-outline) bg-base-300 px-3 text-(color:--color-muted)",
          @presenter && "min-h-32 justify-center px-5 py-8 sm:min-h-48 xl:gap-4"
        ]}
      >
        <span class={[
          "grid size-9 shrink-0 place-items-center rounded-lg bg-base-200 text-primary",
          @presenter && "xl:size-14"
        ]}>
          <.icon name={@icon} class={["size-5", @presenter && "xl:size-8"]} />
        </span>
        <p class={["text-sm font-medium", @presenter && "sm:text-lg xl:text-3xl"]}>
          {@message}
        </p>
      </div>
    </section>
    """
  end

  # Group the displayed code for reading at a distance.
  defp display_code(code) do
    {first, second} = String.split_at(code, div(String.length(code), 2))
    first <> " " <> second
  end
end

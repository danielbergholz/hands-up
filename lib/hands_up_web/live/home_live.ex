defmodule HandsUpWeb.HomeLive do
  use HandsUpWeb, :live_view

  alias HandsUp.Events
  alias HandsUp.Events.Event

  @impl true
  def mount(_params, _session, socket) do
    {:ok,
     socket
     |> assign(:page_title, "Live Q&A")
     |> assign(:event_form, to_form(Events.change_event(%Event{})))
     |> assign(:join_form, to_form(%{"code" => ""}, as: :join))}
  end

  @impl true
  def handle_event("validate_event", %{"event" => params}, socket) do
    form =
      %Event{}
      |> Events.change_event(params)
      |> Map.put(:action, :validate)
      |> to_form()

    {:noreply, assign(socket, :event_form, form)}
  end

  def handle_event("create_event", %{"event" => params}, socket) do
    case Events.create_event(params) do
      {:ok, event} ->
        {:noreply, push_navigate(socket, to: ~p"/e/#{event.code}")}

      {:error, changeset} ->
        {:noreply, assign(socket, :event_form, to_form(changeset))}
    end
  end

  def handle_event("join_event", %{"join" => %{"code" => code}}, socket) do
    case Events.get_event_by_code(code) do
      %Event{code: code} ->
        {:noreply, push_navigate(socket, to: ~p"/e/#{code}")}

      nil ->
        form =
          to_form(%{"code" => code},
            as: :join,
            errors: [code: {"No event found with that code", []}]
          )

        {:noreply, assign(socket, :join_form, form)}
    end
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash}>
      <header class="mb-8 max-w-3xl sm:mb-12">
        <h1
          id="home-title"
          class="text-[clamp(2.75rem,8vw,6rem)] leading-[0.98] font-bold tracking-[-0.07em]"
        >
          Live Q&amp;A
          <span class="block text-[0.67em] leading-[1.12] tracking-[-0.055em] text-primary">
            for talks and meetups.
          </span>
        </h1>
      </header>

      <div class="grid gap-4 md:grid-cols-2 md:gap-6">
        <section id="join-event" aria-labelledby="join-event-title" class="app-panel p-5 sm:p-8">
          <div class="mb-5 flex items-start gap-3.5">
            <span class="grid size-11 shrink-0 place-items-center rounded-xl bg-primary text-primary-content">
              <.icon name="hero-arrow-right-end-on-rectangle" class="size-5" />
            </span>
            <div>
              <h2 id="join-event-title" class="text-2xl leading-tight font-bold tracking-tight">
                Join an event
              </h2>
              <p class="mt-1 text-sm text-(color:--color-muted)">
                Enter the code from the presenter’s screen.
              </p>
            </div>
          </div>
          <.form for={@join_form} id="join-form" phx-submit="join_event" class="space-y-3">
            <.input
              field={@join_form[:code]}
              type="text"
              label="Join code"
              maxlength={Events.code_length()}
              autocomplete="off"
              autocapitalize="characters"
              spellcheck="false"
              class="form-input font-mono uppercase tracking-widest"
              error_class="border-error"
            />
            <.button
              id="join-event-button"
              class="action-button w-full bg-primary text-primary-content hover:bg-primary/90"
              phx-disable-with="Joining..."
            >
              Join event <.icon name="hero-arrow-right" class="size-4" />
            </.button>
          </.form>
        </section>

        <section
          id="create-event"
          aria-labelledby="create-event-title"
          class="app-panel p-5 sm:p-8"
        >
          <div class="mb-5 flex items-start gap-3.5">
            <span class="grid size-11 shrink-0 place-items-center rounded-xl bg-base-200 text-primary">
              <.icon name="hero-presentation-chart-line" class="size-5" />
            </span>
            <div>
              <h2 id="create-event-title" class="text-2xl leading-tight font-bold tracking-tight">
                Create an event
              </h2>
              <p class="mt-1 text-sm text-(color:--color-muted)">
                Start a session and get a code to share.
              </p>
            </div>
          </div>
          <.form
            for={@event_form}
            id="event-form"
            phx-change="validate_event"
            phx-submit="create_event"
            class="space-y-3"
          >
            <.input
              field={@event_form[:title]}
              type="text"
              label="Event title"
              placeholder="Name of your talk or meetup"
              autocomplete="off"
              phx-debounce="300"
              class="form-input"
              error_class="border-error"
            />
            <.button
              id="create-event-button"
              class="action-button w-full border border-(--color-outline) bg-base-200 hover:bg-primary/12"
              phx-disable-with="Creating..."
            >
              Create event <.icon name="hero-plus" class="size-4" />
            </.button>
          </.form>
        </section>
      </div>
    </Layouts.app>
    """
  end
end

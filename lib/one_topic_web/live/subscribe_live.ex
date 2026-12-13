defmodule OneTopicWeb.SubscribeLive do
  use OneTopicWeb, :live_view

  alias OneTopic.News
  alias OneTopic.News.Subscriber
  alias OneTopic.Newsletter

  @impl true
  def mount(_params, _session, socket) do
    {:ok,
     socket
     |> assign(:page_title, "Subscribe")
     |> assign(:page_description, "Get one important news topic in your inbox each morning.")
     |> assign(:active, :subscribe)
     |> assign(:form, to_form(News.change_subscriber(%Subscriber{})))
     |> assign(:subscribed, nil)
     |> assign(:email, nil)
     |> assign(:dev_routes, Application.get_env(:one_topic, :dev_routes, false))}
  end

  @impl true
  def handle_event("validate", %{"subscriber" => params}, socket) do
    changeset =
      %Subscriber{}
      |> News.change_subscriber(params)
      |> Map.put(:action, :validate)

    {:noreply, assign(socket, :form, to_form(changeset))}
  end

  @impl true
  def handle_event("save", %{"subscriber" => %{"email" => email}}, socket) do
    case News.subscribe(email) do
      {:ok, subscriber} ->
        if Subscriber.confirmed?(subscriber) do
          {:noreply,
           socket
           |> assign(:subscribed, :already_confirmed)
           |> assign(:email, subscriber.email)}
        else
          case Newsletter.deliver_confirmation(subscriber) do
            {:ok, _email} ->
              {:noreply,
               socket
               |> assign(:subscribed, :confirmation_sent)
               |> assign(:email, subscriber.email)}

            {:error, _reason} ->
              {:noreply,
               put_flash(socket, :error, "We could not send the email. Please try again.")}
          end
        end

      {:error, changeset} ->
        {:noreply, assign(socket, :form, to_form(changeset))}
    end
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} active={@active}>
      <div class="mx-auto grid max-w-4xl gap-10 lg:grid-cols-[1fr_0.9fr] lg:gap-14">
        <div class="animate-rise">
          <p class="text-[11px] font-semibold uppercase tracking-[0.22em] text-accent">Subscribe</p>
          <h1 class="mt-4 text-balance font-serif text-4xl font-semibold tracking-tight text-ink sm:text-5xl">
            One topic. One email. 90 seconds.
          </h1>
          <p class="mt-4 text-lg leading-8 text-muted">
            Get the day's most important story in simple English. One email each morning.
            Unsubscribe anytime.
          </p>

          <ul class="mt-6 space-y-3 text-sm leading-6 text-ink/85">
            <li class="flex items-start gap-3">
              <.icon name="hero-check-circle" class="mt-0.5 size-5 text-accent" />
              One topic, not an endless feed.
            </li>
            <li class="flex items-start gap-3">
              <.icon name="hero-check-circle" class="mt-0.5 size-5 text-accent" />
              Simple English, with a small "words to know" list.
            </li>
            <li class="flex items-start gap-3">
              <.icon name="hero-check-circle" class="mt-0.5 size-5 text-accent" />
              Read it, listen to it, or skim the 3 bullets.
            </li>
          </ul>

          <p class="mt-8 text-xs leading-5 text-muted">
            We only use your email to send the daily brief. No ads, no tracking pixels, no
            sharing your address.
          </p>
        </div>

        <div class="animate-rise-delayed">
          <div class="rounded-3xl border border-line bg-white/70 p-6 shadow-sm sm:p-8">
            <%= cond do %>
              <% @subscribed == :confirmation_sent -> %>
                <div class="flex size-11 items-center justify-center rounded-full bg-emerald-100 text-emerald-800">
                  <.icon name="hero-envelope" class="size-5" />
                </div>
                <h2 class="mt-4 font-serif text-2xl font-semibold text-ink">Check your inbox</h2>
                <p class="mt-2 text-sm leading-6 text-muted">
                  We sent a confirmation link to <span class="font-semibold text-ink">{@email}</span>.
                  Click it to join.
                </p>
                <p class="mt-4 text-xs leading-5 text-muted">
                  When you confirm, you will start getting the next morning brief.
                </p>
                <%= if @dev_routes do %>
                  <p class="mt-4 rounded-xl bg-paper-deep/60 p-3 text-xs leading-5 text-muted">
                    Development: open the local mailbox at
                    <.link href="/dev/mailbox" class="font-semibold text-accent hover:text-ink">
                      /dev/mailbox
                    </.link>
                    to read the email.
                  </p>
                <% end %>
              <% @subscribed == :already_confirmed -> %>
                <div class="flex size-11 items-center justify-center rounded-full bg-emerald-100 text-emerald-800">
                  <.icon name="hero-check" class="size-5" />
                </div>
                <h2 class="mt-4 font-serif text-2xl font-semibold text-ink">
                  You're already subscribed
                </h2>
                <p class="mt-2 text-sm leading-6 text-muted">
                  <span class="font-semibold text-ink">{@email}</span> is on the list. See you
                  tomorrow morning.
                </p>
                <.link
                  navigate={~p"/"}
                  class="mt-5 inline-flex items-center gap-2 rounded-full bg-ink px-4 py-2.5 text-sm font-semibold text-paper transition hover:bg-accent"
                >
                  Read today's brief <.icon name="hero-arrow-right" class="size-3.5" />
                </.link>
              <% true -> %>
                <h2 class="font-serif text-2xl font-semibold text-ink">Get the next brief</h2>
                <p class="mt-2 text-sm leading-6 text-muted">
                  Enter your email. We will send one confirmation link.
                </p>

                <.form
                  for={@form}
                  id="subscribe-form"
                  phx-change="validate"
                  phx-submit="save"
                  class="mt-5"
                >
                  <.input
                    field={@form[:email]}
                    type="email"
                    label="Email address"
                    placeholder="you@example.com"
                    autocomplete="email"
                    required
                  />

                  <.button type="submit" class="w-full">
                    Subscribe <.icon name="hero-arrow-right" class="size-4" />
                  </.button>

                  <p class="mt-3 text-center text-xs leading-5 text-muted">
                    One email each morning. No ads. Unsubscribe anytime.
                  </p>
                </.form>
            <% end %>
          </div>
        </div>
      </div>
    </Layouts.app>
    """
  end
end

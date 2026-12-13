defmodule OneTopicWeb.SubscribeLive do
  use OneTopicWeb, :live_view

  alias OneTopic.News
  alias OneTopic.News.Subscriber
  alias OneTopic.Newsletter
  alias OneTopicWeb.Locale

  @impl true
  def mount(_params, session, socket) do
    locale = Locale.from_session(session)

    {:ok,
     socket
     |> assign(:locale, locale)
     |> assign(:page_title, t(locale, :subscribe_title))
     |> assign(:page_description, t(locale, :subscribe_intro))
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
    case News.subscribe(email, socket.assigns.locale) do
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
              {:noreply, put_flash(socket, :error, t(socket.assigns.locale, :subscribe_error))}
          end
        end

      {:error, changeset} ->
        {:noreply, assign(socket, :form, to_form(changeset))}
    end
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} active={@active} locale={@locale}>
      <div class="mx-auto grid max-w-4xl gap-10 lg:grid-cols-[1fr_0.9fr] lg:gap-14">
        <div class="animate-rise">
          <p class="text-[11px] font-semibold uppercase tracking-[0.22em] text-accent">
            {t(@locale, :subscribe_title)}
          </p>
          <h1 class="mt-4 text-balance font-serif text-4xl font-semibold tracking-tight text-ink sm:text-5xl">
            {t(@locale, :subscribe_heading)}
          </h1>
          <p class="mt-4 text-lg leading-8 text-muted">
            {t(@locale, :subscribe_intro)}
          </p>

          <ul class="mt-6 space-y-3 text-sm leading-6 text-ink/85">
            <li class="flex items-start gap-3">
              <.icon name="hero-check-circle" class="mt-0.5 size-5 text-accent" />
              {t(@locale, :subscribe_point1)}
            </li>
            <li class="flex items-start gap-3">
              <.icon name="hero-check-circle" class="mt-0.5 size-5 text-accent" />
              {t(@locale, :subscribe_point2)}
            </li>
            <li class="flex items-start gap-3">
              <.icon name="hero-check-circle" class="mt-0.5 size-5 text-accent" />
              {t(@locale, :subscribe_point3)}
            </li>
          </ul>

          <p class="mt-8 text-xs leading-5 text-muted">
            {t(@locale, :subscribe_privacy)}
          </p>
        </div>

        <div class="animate-rise-delayed">
          <div class="rounded-3xl border border-line bg-white/70 p-6 shadow-sm sm:p-8">
            <%= cond do %>
              <% @subscribed == :confirmation_sent -> %>
                <div class="flex size-11 items-center justify-center rounded-full bg-emerald-100 text-emerald-800">
                  <.icon name="hero-envelope" class="size-5" />
                </div>
                <h2 class="mt-4 font-serif text-2xl font-semibold text-ink">
                  {t(@locale, :check_inbox_title)}
                </h2>
                <p class="mt-2 text-sm leading-6 text-muted">
                  {t(@locale, :check_inbox_text, %{email: @email})}
                </p>
                <p class="mt-4 text-xs leading-5 text-muted">
                  {t(@locale, :check_inbox_note)}
                </p>
                <%= if @dev_routes do %>
                  <p class="mt-4 rounded-xl bg-paper-deep/60 p-3 text-xs leading-5 text-muted">
                    {t(@locale, :dev_mailbox_prefix)}
                    <.link href="/dev/mailbox" class="font-semibold text-accent hover:text-ink">
                      /dev/mailbox
                    </.link>
                  </p>
                <% end %>
              <% @subscribed == :already_confirmed -> %>
                <div class="flex size-11 items-center justify-center rounded-full bg-emerald-100 text-emerald-800">
                  <.icon name="hero-check" class="size-5" />
                </div>
                <h2 class="mt-4 font-serif text-2xl font-semibold text-ink">
                  {t(@locale, :already_title)}
                </h2>
                <p class="mt-2 text-sm leading-6 text-muted">
                  {t(@locale, :already_text, %{email: @email})}
                </p>
                <.link
                  navigate={~p"/"}
                  class="mt-5 inline-flex items-center gap-2 rounded-full bg-ink px-4 py-2.5 text-sm font-semibold text-paper transition hover:bg-accent"
                >
                  {t(@locale, :read_today)} <.icon name="hero-arrow-right" class="size-3.5" />
                </.link>
              <% true -> %>
                <h2 class="font-serif text-2xl font-semibold text-ink">
                  {t(@locale, :subscribe_form_title)}
                </h2>
                <p class="mt-2 text-sm leading-6 text-muted">
                  {t(@locale, :subscribe_form_text)}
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
                    label={t(@locale, :email_label)}
                    placeholder={t(@locale, :email_placeholder)}
                    autocomplete="email"
                    required
                  />

                  <.button type="submit" class="w-full">
                    {t(@locale, :subscribe_button)} <.icon name="hero-arrow-right" class="size-4" />
                  </.button>

                  <p class="mt-3 text-center text-xs leading-5 text-muted">
                    {t(@locale, :subscribe_note)}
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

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
      <div class="mx-auto max-w-[560px] py-2 sm:py-5">
        <%!-- Classic newspaper home-delivery coupon with courier character art --%>
        <section class="relative overflow-hidden rounded-[20px] border border-dashed border-ink/45 bg-surface animate-rise">
          <div class="px-6 pt-6 pb-5 sm:px-9 sm:pt-8">
            <div class="flex items-center justify-between gap-2">
              <p class="meta-mono text-signal-deep">
                {t(@locale, :newspaper_clip_label)}
              </p>
              <span class="meta-mono text-muted">{t(@locale, :badge_90_sec)}</span>
            </div>

            <figure class="my-4">
              <img
                src={~p"/images/art/subscribe-courier.jpg"}
                alt=""
                class="news-vignette-frame mx-auto max-h-48 w-auto object-contain"
                width="480"
                height="270"
              />
            </figure>

            <h1 class="text-balance font-display text-[32px] font-semibold leading-[1.16] text-ink sm:text-[40px]">
              {t(@locale, :subscribe_poster_heading)}
            </h1>

            <p class="mt-3 text-[16px] leading-[1.72] text-ink-soft thai-body">
              {t(@locale, :subscribe_intro)}
            </p>
          </div>

          <div class="ticket-perforation" aria-hidden="true"></div>

          <div class="p-6 sm:p-9">
            <%= cond do %>
              <% @subscribed == :confirmation_sent -> %>
                <div class="relative">
                  <span class="riso-stamp absolute right-0 top-0 border-signal text-[11px] text-signal">
                    {t(@locale, :subscribe_confirmed_stamp)}
                  </span>

                  <h2 class="pr-24 font-display text-2xl font-semibold text-ink">
                    {t(@locale, :check_inbox_title)}
                  </h2>
                  <p class="mt-2.5 text-[16px] leading-7 text-ink-soft">
                    {t(@locale, :check_inbox_text, %{email: @email})}
                  </p>
                  <p class="mt-3 text-sm leading-6 text-muted">
                    {t(@locale, :check_inbox_note)}
                  </p>
                  <%= if @dev_routes do %>
                    <p class="mt-4 border-t border-dashed border-line pt-3 text-xs leading-5 text-muted">
                      {t(@locale, :dev_mailbox_prefix)}
                      <.link
                        href="/dev/mailbox"
                        class="font-semibold text-signal-deep underline underline-offset-4 hover:text-ink"
                      >
                        /dev/mailbox
                      </.link>
                    </p>
                  <% end %>
                </div>
              <% @subscribed == :already_confirmed -> %>
                <div class="relative">
                  <span class="riso-stamp absolute right-0 top-0 border-mint-ink bg-mint/60 text-[11px] text-mint-ink">
                    {t(@locale, :subscribe_already_stamp)}
                  </span>

                  <h2 class="pr-28 font-display text-2xl font-semibold text-ink">
                    {t(@locale, :already_title)}
                  </h2>
                  <p class="mt-2.5 text-[16px] leading-7 text-ink-soft">
                    {t(@locale, :already_text, %{email: @email})}
                  </p>
                  <.link
                    navigate={~p"/brief"}
                    class="mt-6 inline-flex min-h-12 items-center gap-2 rounded-full border border-card-strong bg-ink px-5 text-sm font-semibold text-paper btn-press hover:bg-signal hover:text-on-signal hover:border-signal"
                  >
                    {t(@locale, :read_today)} <.icon name="hero-arrow-right" class="size-4" />
                  </.link>
                </div>
              <% true -> %>
                <h2 class="font-display text-xl font-semibold text-ink">
                  {t(@locale, :subscribe_form_title)}
                </h2>
                <p class="mt-1 text-[15px] leading-6 text-muted">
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
                    class="min-h-12 w-full rounded-none border-0 border-b border-ink bg-transparent px-0 py-2.5 text-lg text-ink placeholder:text-muted/60 transition focus:border-b-2 focus:border-signal focus:outline-none"
                    error_class="border-signal"
                    required
                  />

                  <.button type="submit" variant="signal" class="mt-2 w-full">
                    {t(@locale, :subscribe_button)}
                    <.icon name="hero-arrow-right" class="size-4" />
                  </.button>

                  <p class="mt-4 text-center text-[13px] leading-5 text-muted">
                    {t(@locale, :subscribe_note)}
                  </p>
                </.form>
            <% end %>
          </div>
        </section>

        <p class="mt-5 px-2 text-center text-[13px] leading-6 text-muted">
          {t(@locale, :subscribe_privacy)}
        </p>
      </div>
    </Layouts.app>
    """
  end
end

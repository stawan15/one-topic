defmodule OneTopicWeb.Layouts do
  @moduledoc """
  Minimal 3-destination Night Wire / Signal Print layout chrome for One Topic.
  """

  use OneTopicWeb, :html

  alias OneTopicWeb.Locale

  embed_templates "layouts/*"

  attr :flash, :map, required: true, doc: "the map of flash messages"

  attr :current_scope, :map,
    default: nil,
    doc: "the current scope, kept for future authenticated areas"

  attr :active, :atom, default: nil
  attr :locale, :string, default: "en"

  slot :inner_block, required: true

  def app(assigns) do
    assigns = assign(assigns, :today_date, Locale.format_date(assigns.locale, Date.utc_today()))

    ~H"""
    <div class="flex min-h-screen flex-col">
      <%!-- 2px Signal Red reading progress hairline --%>
      <div
        id="reading-progress"
        phx-hook=".ReadingProgress"
        class="fixed inset-x-0 top-0 z-[80] h-[2px] origin-left bg-signal"
        style="transform: scaleX(0)"
        aria-hidden="true"
      >
      </div>

      <%!-- Streamlined newspaper masthead: Wordmark · 2 primary links · Theme / EN-ไทย / Subscribe --%>
      <header class="sticky top-0 z-50 bg-paper/95 backdrop-blur-sm">
        <div class="mx-auto flex h-14 max-w-5xl items-center justify-between gap-3 px-4 sm:px-8">
          <.link
            navigate={~p"/"}
            class="inline-flex min-h-[44px] shrink-0 items-baseline gap-2.5"
            aria-label="One Topic home"
          >
            <span
              lang="en"
              class="font-display text-[23px] font-bold leading-none tracking-[-0.025em] text-ink sm:text-[25px]"
            >
              One Topic<span class="text-signal">.</span>
            </span>
            <span class="hidden border-l border-line pl-2.5 text-xs text-muted lg:inline">
              {@today_date}
            </span>
          </.link>

          <nav aria-label="Main" class="hidden items-center gap-7 sm:flex">
            <.nav_link to={~p"/"} active={@active == :news}>
              {t(@locale, :nav_news)}
            </.nav_link>
            <.nav_link to={~p"/brief"} active={@active == :brief}>
              {t(@locale, :nav_brief)}
            </.nav_link>
          </nav>

          <div class="flex shrink-0 items-center gap-2 sm:gap-2.5">
            <button
              id="theme-toggle"
              type="button"
              phx-hook="ThemeToggle"
              aria-label="Toggle light and dark theme"
              aria-pressed="false"
              class="inline-flex size-9 items-center justify-center rounded-full border border-line bg-surface/85 text-muted transition hover:border-ink/60 hover:text-ink"
            >
              <.icon name="hero-sun" class="theme-icon-sun size-[17px]" />
              <.icon name="hero-moon" class="theme-icon-moon size-[17px]" />
            </button>

            <div
              class="inline-flex items-center rounded-full border border-line bg-surface/85 p-0.5"
              aria-label="Language"
            >
              <a
                href={~p"/locale/en"}
                lang="en"
                class={[
                  "inline-flex min-h-[32px] min-w-[36px] items-center justify-center rounded-full px-2.5 font-mono text-[11px] font-semibold tracking-[0.06em] transition",
                  if(@locale == "en",
                    do: "bg-ink text-paper",
                    else: "text-muted hover:text-ink"
                  )
                ]}
              >
                EN
              </a>
              <a
                href={~p"/locale/th"}
                lang="th"
                class={[
                  "inline-flex min-h-[32px] min-w-[36px] items-center justify-center rounded-full px-2.5 text-xs font-semibold transition",
                  if(@locale == "th",
                    do: "bg-ink text-paper",
                    else: "text-muted hover:text-ink"
                  )
                ]}
              >
                ไทย
              </a>
            </div>

            <%= if @active == :admin do %>
              <.link
                navigate={~p"/"}
                class="inline-flex min-h-[36px] items-center rounded-full border border-line bg-surface px-3.5 text-xs font-semibold text-ink transition hover:border-ink"
              >
                {t(@locale, :view_site)}
              </.link>
            <% else %>
              <.link
                navigate={~p"/subscribe"}
                class={[
                  "hidden min-h-[36px] items-center rounded-full px-4 text-xs font-semibold transition sm:inline-flex",
                  if(@active == :subscribe,
                    do: "bg-signal text-on-signal",
                    else: "bg-ink text-paper hover:bg-signal hover:text-on-signal"
                  )
                ]}
              >
                {t(@locale, :nav_subscribe)}
              </.link>
            <% end %>
          </div>
        </div>
        <div class="news-double-rule mx-auto max-w-5xl opacity-80" aria-hidden="true"></div>
      </header>

      <main class="mx-auto w-full max-w-5xl flex-1 px-4 pb-28 pt-5 sm:px-8 sm:pb-20 sm:pt-9">
        {render_slot(@inner_block)}
      </main>

      <footer class="border-t border-line">
        <div class="mx-auto flex max-w-5xl flex-col gap-3 px-4 pt-6 pb-28 text-sm text-muted sm:flex-row sm:items-center sm:justify-between sm:px-8 sm:pb-8">
          <p>{t(@locale, :footer_tagline)}</p>
          <div class="flex flex-wrap items-center gap-x-5 gap-y-2 font-medium">
            <.link navigate={~p"/"} class="transition hover:text-ink">
              {t(@locale, :nav_news)}
            </.link>
            <.link navigate={~p"/brief"} class="transition hover:text-ink">
              {t(@locale, :nav_brief)}
            </.link>
            <.link navigate={~p"/subscribe"} class="transition hover:text-ink">
              {t(@locale, :nav_subscribe)}
            </.link>
          </div>
        </div>
      </footer>

      <%!-- 3-tab floating mobile bottom dock: News · Brief · Subscribe --%>
      <nav
        :if={@active != :admin}
        id="mobile-bottom-dock"
        aria-label="Main mobile"
        class="pointer-events-none fixed inset-x-0 bottom-0 z-50 px-3 pb-3 sm:hidden"
        style="padding-bottom: max(0.75rem, env(safe-area-inset-bottom))"
      >
        <div class="pointer-events-auto mx-auto grid max-w-sm grid-cols-3 rounded-2xl border border-line bg-surface/95 px-1.5 py-1 dock-float backdrop-blur-md">
          <.tab_link
            to={~p"/"}
            active={@active == :news}
            icon="hero-newspaper"
            label={t(@locale, :nav_news)}
          />
          <.tab_link
            to={~p"/brief"}
            active={@active == :brief}
            icon="hero-book-open"
            label={t(@locale, :nav_brief)}
          />
          <.tab_link
            to={~p"/subscribe"}
            active={@active == :subscribe}
            icon="hero-envelope"
            label={t(@locale, :nav_subscribe)}
          />
        </div>
      </nav>

      <.flash_group flash={@flash} />
    </div>

    <script :type={Phoenix.LiveView.ColocatedHook} name=".ReadingProgress">
      export default {
        mounted() {
          this.onScroll = () => {
            const doc = document.documentElement
            const max = doc.scrollHeight - doc.clientHeight
            const ratio = max > 0 ? Math.min(1, Math.max(0, doc.scrollTop / max)) : 0
            this.el.style.transform = `scaleX(${ratio})`
          }
          window.addEventListener("scroll", this.onScroll, { passive: true })
          window.addEventListener("resize", this.onScroll)
          this.onScroll()
        },
        destroyed() {
          window.removeEventListener("scroll", this.onScroll)
          window.removeEventListener("resize", this.onScroll)
        }
      }
    </script>
    """
  end

  attr :to, :string, required: true
  attr :active, :boolean, default: false
  slot :inner_block, required: true

  def nav_link(assigns) do
    ~H"""
    <.link
      navigate={@to}
      class={[
        "inline-flex h-14 items-center whitespace-nowrap border-b-2 text-[15px] font-medium transition",
        if(@active,
          do: "border-signal font-semibold text-ink",
          else: "border-transparent text-muted hover:text-ink"
        )
      ]}
    >
      {render_slot(@inner_block)}
    </.link>
    """
  end

  attr :to, :string, required: true
  attr :active, :boolean, default: false
  attr :icon, :string, required: true
  attr :label, :string, required: true

  def tab_link(assigns) do
    ~H"""
    <.link
      navigate={@to}
      aria-current={if(@active, do: "page")}
      class={[
        "relative flex min-h-[46px] flex-col items-center justify-center gap-0.5 rounded-xl px-1 py-1 text-[12px] font-medium transition",
        if(@active, do: "font-semibold text-ink", else: "text-muted hover:text-ink")
      ]}
    >
      <.icon name={@icon} class="size-[19px]" />
      <span class="truncate">{@label}</span>
      <span
        :if={@active}
        class="mt-0.5 size-1 rounded-full bg-signal"
        aria-hidden="true"
      >
      </span>
    </.link>
    """
  end

  @doc """
  Shows the flash group with standard titles and content.
  """
  attr :flash, :map, required: true, doc: "the map of flash messages"
  attr :id, :string, default: "flash-group", doc: "the optional id of flash container"

  def flash_group(assigns) do
    ~H"""
    <div id={@id} aria-live="polite">
      <.flash kind={:info} flash={@flash} />
      <.flash kind={:error} flash={@flash} />

      <.flash
        id="client-error"
        kind={:error}
        title={gettext("We can't find the internet")}
        phx-disconnected={show(".phx-client-error #client-error") |> JS.remove_attribute("hidden")}
        phx-connected={hide("#client-error") |> JS.set_attribute({"hidden", ""})}
        hidden
      >
        {gettext("Attempting to reconnect")}
        <.icon name="hero-arrow-path" class="ml-1 size-3 motion-safe:animate-spin" />
      </.flash>

      <.flash
        id="server-error"
        kind={:error}
        title={gettext("Something went wrong!")}
        phx-disconnected={show(".phx-server-error #server-error") |> JS.remove_attribute("hidden")}
        phx-connected={hide("#server-error") |> JS.set_attribute({"hidden", ""})}
        hidden
      >
        {gettext("Attempting to reconnect")}
        <.icon name="hero-arrow-path" class="ml-1 size-3 motion-safe:animate-spin" />
      </.flash>
    </div>
    """
  end
end

defmodule OneTopicWeb.Layouts do
  @moduledoc """
  Layouts and shared chrome for One Topic.
  """

  use OneTopicWeb, :html

  embed_templates "layouts/*"

  attr :flash, :map, required: true, doc: "the map of flash messages"

  attr :current_scope, :map,
    default: nil,
    doc: "the current scope, kept for future authenticated areas"

  attr :active, :atom, default: nil

  slot :inner_block, required: true

  def app(assigns) do
    ~H"""
    <div class="min-h-screen">
      <div
        id="reading-progress"
        phx-hook=".ReadingProgress"
        class="fixed inset-x-0 top-0 z-[80] h-0.5 origin-left bg-accent"
        style="transform: scaleX(0)"
        aria-hidden="true"
      >
      </div>

      <header class="sticky top-0 z-50 border-b border-line/80 bg-paper/85 backdrop-blur-md">
        <div class="mx-auto flex max-w-5xl items-center justify-between gap-3 px-5 py-3.5 sm:px-8">
          <.link navigate={~p"/"} class="group flex items-center gap-2.5" aria-label="One Topic home">
            <span class="grid size-8 place-items-center rounded-full bg-ink text-paper transition-colors group-hover:bg-accent">
              <span class="size-2 rounded-full bg-paper"></span>
            </span>
            <span class="font-serif text-xl font-semibold tracking-tight text-ink">One Topic</span>
          </.link>

          <nav aria-label="Main" class="hidden items-center gap-1 sm:flex">
            <.nav_link to={~p"/"} active={@active == :today}>Today</.nav_link>
            <.nav_link to={~p"/archive"} active={@active == :archive}>Archive</.nav_link>
            <.nav_link to={~p"/about"} active={@active == :about}>About</.nav_link>
          </nav>

          <div class="flex items-center gap-2">
            <%= if @active == :admin do %>
              <.link
                navigate={~p"/"}
                class="rounded-full border border-line bg-white/70 px-4 py-2 text-sm font-semibold text-ink transition hover:border-accent/40 hover:bg-white"
              >
                View site
              </.link>
            <% else %>
              <.link
                navigate={~p"/subscribe"}
                class="inline-flex items-center gap-1.5 rounded-full bg-ink px-4 py-2 text-sm font-semibold text-paper transition hover:bg-accent"
              >
                Subscribe <.icon name="hero-arrow-right" class="size-3.5" />
              </.link>
            <% end %>
          </div>
        </div>

        <nav
          aria-label="Main mobile"
          class="flex gap-1 overflow-x-auto border-t border-line/60 px-5 py-2 sm:hidden"
        >
          <.nav_link to={~p"/"} active={@active == :today}>Today</.nav_link>
          <.nav_link to={~p"/archive"} active={@active == :archive}>Archive</.nav_link>
          <.nav_link to={~p"/about"} active={@active == :about}>About</.nav_link>
        </nav>
      </header>

      <main class="mx-auto w-full max-w-5xl px-5 pb-20 pt-10 sm:px-8 sm:pt-14">
        {render_slot(@inner_block)}
      </main>

      <footer class="border-t border-line/80">
        <div class="mx-auto flex max-w-5xl flex-col gap-3 px-5 py-8 text-sm text-muted sm:flex-row sm:items-center sm:justify-between sm:px-8">
          <p>One important story a day. About 90 seconds. No endless feed.</p>
          <div class="flex items-center gap-4">
            <.link navigate={~p"/archive"} class="transition hover:text-ink">Archive</.link>
            <.link navigate={~p"/subscribe"} class="transition hover:text-ink">Subscribe</.link>
            <.link navigate={~p"/about"} class="transition hover:text-ink">About</.link>
          </div>
        </div>
      </footer>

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
        "whitespace-nowrap rounded-full px-3.5 py-2 text-sm font-medium transition",
        if(@active,
          do: "bg-ink text-paper",
          else: "text-muted hover:bg-white/70 hover:text-ink"
        )
      ]}
    >
      {render_slot(@inner_block)}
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

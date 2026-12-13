defmodule OneTopicWeb.CoreComponents do
  @moduledoc """
  Restrained Signal Print UI primitives shared by the public site and the admin.
  """

  use Phoenix.Component
  use Gettext, backend: OneTopicWeb.Gettext

  alias Phoenix.LiveView.JS

  @doc """
  Renders a flash notice.
  """
  attr :id, :string, doc: "the optional id of flash container"
  attr :flash, :map, default: %{}, doc: "the map of flash messages to display"
  attr :title, :string, default: nil
  attr :kind, :atom, values: [:info, :error], doc: "used for styling and flash lookup"
  attr :rest, :global, doc: "the arbitrary HTML attributes to add to the flash container"
  slot :inner_block, doc: "the optional inner block that renders the flash message"

  def flash(assigns) do
    assigns = assign_new(assigns, :id, fn -> "flash-#{assigns.kind}" end)

    ~H"""
    <div
      :if={msg = render_slot(@inner_block) || Phoenix.Flash.get(@flash, @kind)}
      id={@id}
      phx-click={JS.push("lv:clear-flash", value: %{key: @kind}) |> hide("##{@id}")}
      role="alert"
      class="fixed inset-x-4 top-4 z-[70] sm:left-auto sm:right-6 sm:w-96"
      {@rest}
    >
      <div class={[
        "flex items-start gap-3 rounded-xl border px-4 py-3 text-sm dock-float",
        @kind == :info && "border-line bg-surface text-ink",
        @kind == :error && "border-signal bg-signal text-on-signal"
      ]}>
        <.icon
          :if={@kind == :info}
          name="hero-information-circle"
          class="mt-0.5 size-5 shrink-0 text-signal"
        />
        <.icon
          :if={@kind == :error}
          name="hero-exclamation-circle"
          class="mt-0.5 size-5 shrink-0 text-on-signal"
        />
        <div class="flex-1">
          <p :if={@title} class="font-semibold">{@title}</p>
          <p class="leading-6">{msg}</p>
        </div>
        <button
          type="button"
          class="rounded-full p-1 opacity-60 transition hover:opacity-100"
          aria-label={gettext("close")}
        >
          <.icon name="hero-x-mark" class="size-4" />
        </button>
      </div>
    </div>
    """
  end

  @doc """
  Renders a button or a link that looks like a button.
  """
  attr :rest, :global, include: ~w(href navigate patch method download name value disabled)
  attr :class, :any
  attr :variant, :string, values: ~w(primary signal secondary ghost danger), default: "primary"
  slot :inner_block, required: true

  def button(%{rest: rest} = assigns) do
    variants = %{
      "primary" =>
        "border border-card-strong bg-ink text-paper btn-press hover:bg-signal hover:text-on-signal hover:border-signal",
      "signal" => "border border-card-strong bg-signal text-on-signal btn-press hover:opacity-90",
      "secondary" =>
        "border border-line bg-surface text-ink transition hover:border-ink/60 hover:bg-paper-deep",
      "ghost" => "text-muted transition hover:bg-paper-deep/60 hover:text-ink",
      "danger" => "bg-signal text-on-signal transition hover:opacity-90"
    }

    assigns =
      assign(assigns, :class, [
        "inline-flex min-h-12 items-center justify-center gap-2 rounded-full px-5 py-2.5 text-sm font-semibold focus-visible:outline-2 focus-visible:outline-offset-2 disabled:opacity-50",
        Map.fetch!(variants, assigns.variant),
        Map.get(assigns, :class)
      ])

    if rest[:href] || rest[:navigate] || rest[:patch] do
      ~H"""
      <.link class={@class} {@rest}>
        {render_slot(@inner_block)}
      </.link>
      """
    else
      ~H"""
      <button class={@class} {@rest}>
        {render_slot(@inner_block)}
      </button>
      """
    end
  end

  @doc """
  Renders an input with a label and error messages.
  """
  attr :id, :any, default: nil
  attr :name, :any
  attr :label, :string, default: nil
  attr :value, :any

  attr :type, :string,
    default: "text",
    values: ~w(checkbox color date datetime-local email file month number password
               search select tel text textarea time url week hidden)

  attr :field, Phoenix.HTML.FormField,
    doc: "a form field struct retrieved from the form, for example: @form[:email]"

  attr :errors, :list, default: []
  attr :checked, :boolean, doc: "the checked flag for checkbox inputs"
  attr :prompt, :string, default: nil, doc: "the prompt for select inputs"
  attr :options, :list, doc: "the options to pass to Phoenix.HTML.Form.options_for_select/2"
  attr :multiple, :boolean, default: false, doc: "the multiple flag for select inputs"
  attr :class, :any, default: nil, doc: "the input class to use over defaults"
  attr :error_class, :any, default: nil, doc: "the input error class to use over defaults"

  attr :rest, :global,
    include: ~w(accept autocomplete capture cols disabled form list max maxlength min minlength
                multiple pattern placeholder readonly required rows size step)

  def input(%{field: %Phoenix.HTML.FormField{} = field} = assigns) do
    errors = if Phoenix.Component.used_input?(field), do: field.errors, else: []

    assigns
    |> assign(field: nil, id: assigns.id || field.id)
    |> assign(:errors, Enum.map(errors, &translate_error(&1)))
    |> assign_new(:name, fn -> if assigns.multiple, do: field.name <> "[]", else: field.name end)
    |> assign_new(:value, fn -> field.value end)
    |> input()
  end

  def input(%{type: "hidden"} = assigns) do
    ~H"""
    <input type="hidden" id={@id} name={@name} value={@value} {@rest} />
    """
  end

  def input(%{type: "checkbox"} = assigns) do
    assigns =
      assign_new(assigns, :checked, fn ->
        Phoenix.HTML.Form.normalize_value("checkbox", assigns[:value])
      end)

    ~H"""
    <div class="mb-5">
      <label
        for={@id}
        class="flex cursor-pointer items-start gap-3 rounded-xl border border-line bg-surface px-3.5 py-3 transition hover:border-ink/40"
      >
        <input
          type="hidden"
          name={@name}
          value="false"
          disabled={@rest[:disabled]}
          form={@rest[:form]}
        />
        <input
          type="checkbox"
          id={@id}
          name={@name}
          value="true"
          checked={@checked}
          class={@class || "mt-0.5 size-4 rounded border-line text-signal focus:ring-signal"}
          {@rest}
        />
        <span class="text-sm leading-6 text-ink">{@label}</span>
      </label>
      <.error :for={msg <- @errors}>{msg}</.error>
    </div>
    """
  end

  def input(%{type: "select"} = assigns) do
    ~H"""
    <div class="mb-5 space-y-2">
      <label for={@id}>
        <span :if={@label} class="mb-2 block text-sm font-medium text-ink">{@label}</span>
        <select
          id={@id}
          name={@name}
          class={[
            @class ||
              "min-h-12 w-full appearance-none rounded-xl border border-line bg-surface px-3.5 py-2.5 text-base text-ink transition focus:border-ink focus:outline-none",
            @errors != [] && (@error_class || "border-signal")
          ]}
          multiple={@multiple}
          {@rest}
        >
          <option :if={@prompt} value="">{@prompt}</option>
          {Phoenix.HTML.Form.options_for_select(@options, @value)}
        </select>
      </label>
      <.error :for={msg <- @errors}>{msg}</.error>
    </div>
    """
  end

  def input(%{type: "textarea"} = assigns) do
    ~H"""
    <div class="mb-5 space-y-2">
      <label for={@id}>
        <span :if={@label} class="mb-2 block text-sm font-medium text-ink">{@label}</span>
        <textarea
          id={@id}
          name={@name}
          class={[
            @class ||
              "min-h-32 w-full rounded-xl border border-line bg-surface px-3.5 py-3 text-base leading-7 text-ink transition placeholder:text-muted/65 focus:border-ink focus:outline-none",
            @errors != [] && (@error_class || "border-signal")
          ]}
          {@rest}
        >{Phoenix.HTML.Form.normalize_value("textarea", @value)}</textarea>
      </label>
      <.error :for={msg <- @errors}>{msg}</.error>
    </div>
    """
  end

  def input(assigns) do
    ~H"""
    <div class="mb-5 space-y-2">
      <label for={@id}>
        <span :if={@label} class="mb-2 block text-sm font-medium text-ink">{@label}</span>
        <input
          type={@type}
          name={@name}
          id={@id}
          value={Phoenix.HTML.Form.normalize_value(@type, @value)}
          class={[
            @class ||
              "min-h-12 w-full rounded-xl border border-line bg-surface px-3.5 py-2.5 text-base text-ink transition placeholder:text-muted/65 focus:border-ink focus:outline-none",
            @errors != [] && (@error_class || "border-signal")
          ]}
          {@rest}
        />
      </label>
      <.error :for={msg <- @errors}>{msg}</.error>
    </div>
    """
  end

  defp error(assigns) do
    ~H"""
    <p class="mt-1.5 flex items-center gap-1.5 text-sm font-medium text-signal-deep">
      <.icon name="hero-exclamation-circle" class="size-4 shrink-0" />
      {render_slot(@inner_block)}
    </p>
    """
  end

  @doc """
  Renders a Heroicon.
  """
  attr :name, :string, required: true
  attr :class, :any, default: "size-4"

  def icon(%{name: "hero-" <> _} = assigns) do
    ~H"""
    <span class={[@name, @class]} aria-hidden="true" />
    """
  end

  ## JS Commands

  def show(js \\ %JS{}, selector) do
    JS.show(js,
      to: selector,
      time: 220,
      transition:
        {"transition-all ease-out duration-200",
         "opacity-0 translate-y-3 sm:translate-y-0 sm:scale-95",
         "opacity-100 translate-y-0 sm:scale-100"}
    )
  end

  def hide(js \\ %JS{}, selector) do
    JS.hide(js,
      to: selector,
      time: 180,
      transition:
        {"transition-all ease-in duration-150", "opacity-100 translate-y-0 sm:scale-100",
         "opacity-0 translate-y-3 sm:translate-y-0 sm:scale-95"}
    )
  end

  @doc """
  Translates an error message using gettext.
  """
  def translate_error({msg, opts}) do
    if count = opts[:count] do
      Gettext.dngettext(OneTopicWeb.Gettext, "errors", msg, msg, count, opts)
    else
      Gettext.dgettext(OneTopicWeb.Gettext, "errors", msg, opts)
    end
  end

  @doc """
  Translates the errors for a field from a keyword list of errors.
  """
  def translate_errors(errors, field) when is_list(errors) do
    for {^field, {msg, opts}} <- errors, do: translate_error({msg, opts})
  end
end

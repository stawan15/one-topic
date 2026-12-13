defmodule OneTopic.News do
  @moduledoc """
  The news briefs context: daily topics, glossary terms, and subscribers.
  """

  import Ecto.Query, warn: false

  alias OneTopic.Repo
  alias OneTopic.News.{AISetting, Article, Delivery, GlossaryTerm, Source, Subscriber, Topic}

  def categories, do: Topic.categories()
  def levels, do: Topic.levels()
  def locales, do: Topic.locales()

  ## Topics

  def list_topics do
    Topic
    |> order_by([t], desc: t.published_on, desc: t.inserted_at)
    |> preload(:glossary_terms)
    |> Repo.all()
  end

  def list_published_topics(locale \\ "en", take \\ nil) do
    query =
      from t in Topic,
        where: t.status == :published and t.locale == ^locale,
        order_by: [desc: t.published_on, desc: t.inserted_at],
        preload: [:glossary_terms]

    query = if take, do: limit(query, ^take), else: query
    Repo.all(query)
  end

  def get_topic!(id) do
    Repo.get!(Topic, id)
    |> Repo.preload(:glossary_terms)
  end

  def get_published_topic_by_slug(slug) do
    Repo.one(
      from t in Topic,
        where: t.slug == ^slug and t.status == :published,
        preload: [:glossary_terms]
    )
  end

  def get_published_topic_by_slug!(slug) do
    Repo.one!(
      from t in Topic,
        where: t.slug == ^slug and t.status == :published,
        preload: [:glossary_terms]
    )
  end

  def get_today_topic(locale \\ "en") do
    today = Date.utc_today()

    Repo.one(
      from t in Topic,
        where: t.status == :published and t.locale == ^locale and t.published_on <= ^today,
        order_by: [desc: t.published_on, desc: t.inserted_at],
        limit: 1,
        preload: [:glossary_terms]
    )
  end

  def has_real_published_brief_for_date?(locale, date \\ Date.utc_today()) do
    Repo.exists?(
      from t in Topic,
        where:
          t.status == :published and
            t.locale == ^locale and
            t.published_on == ^date and
            t.category != "About"
    )
  end

  def get_previous_topic(%Topic{published_on: date, locale: locale}) do
    Repo.one(
      from t in Topic,
        where: t.status == :published and t.locale == ^locale and t.published_on < ^date,
        order_by: [desc: t.published_on, desc: t.inserted_at],
        limit: 1,
        preload: [:glossary_terms]
    )
  end

  def change_topic(%Topic{} = topic, attrs \\ %{}) do
    Topic.changeset(topic, attrs)
  end

  def save_topic(%Topic{} = topic, attrs, glossary_terms) do
    changeset = Topic.changeset(topic, attrs)

    if changeset.valid? do
      Repo.transaction(fn ->
        case Repo.insert_or_update(changeset) do
          {:ok, topic} ->
            replace_glossary_terms(topic, glossary_terms)
            Repo.preload(topic, :glossary_terms, force: true)

          {:error, changeset} ->
            Repo.rollback(changeset)
        end
      end)
    else
      {:error, changeset}
    end
  end

  def update_status(%Topic{} = topic, status) when status in [:draft, :published] do
    topic
    |> Topic.changeset(%{status: status})
    |> Repo.update()
  end

  def delete_topic(%Topic{} = topic), do: Repo.delete(topic)

  defp replace_glossary_terms(topic, glossary_terms) do
    Repo.delete_all(from g in GlossaryTerm, where: g.topic_id == ^topic.id)

    Enum.each(glossary_terms, fn attrs ->
      %GlossaryTerm{topic_id: topic.id}
      |> GlossaryTerm.changeset(attrs)
      |> Repo.insert!()
    end)
  end

  ## Sources

  def list_sources do
    Repo.all(from s in Source, order_by: [asc: s.name])
  end

  def list_active_sources do
    Repo.all(from s in Source, where: s.active, order_by: [asc: s.name])
  end

  def get_source!(id), do: Repo.get!(Source, id)

  def change_source(%Source{} = source, attrs \\ %{}) do
    Source.changeset(source, attrs)
  end

  def create_source(attrs) do
    %Source{}
    |> Source.changeset(attrs)
    |> Repo.insert()
  end

  def update_source(%Source{} = source, attrs) do
    source
    |> Source.changeset(attrs)
    |> Repo.update()
  end

  def touch_source(%Source{} = source) do
    source
    |> Source.touch_changeset()
    |> Repo.update()
  end

  ## Candidate articles

  def list_candidate_articles(locale \\ "en", take \\ 50) do
    cutoff = DateTime.utc_now() |> DateTime.add(-48, :hour) |> DateTime.truncate(:second)

    query =
      from a in Article,
        join: s in assoc(a, :source),
        where: a.status == :new and a.fetched_at >= ^cutoff,
        order_by: [desc_nulls_last: a.published_at, desc: a.fetched_at, desc: a.id],
        limit: ^take,
        preload: [:source]

    query = if locale, do: where(query, [a, s], s.locale == ^locale), else: query
    Repo.all(query)
  end

  def get_article!(id) do
    Repo.get!(Article, id)
    |> Repo.preload(:source)
  end

  @doc """
  Recent headlines for the public news deck.

  Filters: `:all`, `:th`, `:en`, or `:cyber`.
  """
  def list_recent_articles(filter \\ :all, take \\ 36) do
    cutoff = DateTime.utc_now() |> DateTime.add(-72, :hour) |> DateTime.truncate(:second)
    filter = normalize_article_filter(filter)

    query =
      from a in Article,
        join: s in assoc(a, :source),
        where: a.status != :ignored and a.fetched_at >= ^cutoff,
        order_by: [desc_nulls_last: a.published_at, desc: a.fetched_at, desc: a.id],
        limit: ^take,
        preload: [:source]

    query =
      case filter do
        :th -> where(query, [a, s], s.locale == "th")
        :en -> where(query, [a, s], s.locale == "en")
        :cyber -> where(query, [a, s], s.category == "Cyber")
        :all -> query
      end

    Repo.all(query)
  end

  defp normalize_article_filter(filter) when filter in [:all, :th, :en, :cyber], do: filter
  defp normalize_article_filter("th"), do: :th
  defp normalize_article_filter("en"), do: :en
  defp normalize_article_filter("cyber"), do: :cyber
  defp normalize_article_filter(_filter), do: :all

  def create_article(%Source{} = source, attrs) do
    %Article{source_id: source.id}
    |> Article.changeset(attrs)
    |> Repo.insert(
      # Keep an existing image (including a cached og:image) when the feed
      # returns the same URL without an image.
      on_conflict: {:replace, [:title, :summary, :published_at, :fetched_at]},
      conflict_target: :url
    )
  end

  def ignore_article(%Article{} = article) do
    article
    |> Article.changeset(%{status: :ignored})
    |> Repo.update()
  end

  def mark_article_used_by_url(url) when is_binary(url) do
    from(a in Article, where: a.url == ^url)
    |> Repo.update_all(set: [status: :used])
  end

  def mark_article_used_by_url(_url), do: {0, nil}

  def latest_article_fetched_at do
    Repo.one(from a in Article, select: max(a.fetched_at))
  end

  ## Subscribers

  def subscribe(email, locale \\ "en") do
    email = normalize_email(email)
    locale = if locale in locales(), do: locale, else: "en"

    case Repo.get_by(Subscriber, email: email) do
      nil ->
        %Subscriber{}
        |> Subscriber.changeset(%{email: email, locale: locale})
        |> Ecto.Changeset.put_change(:confirmation_token, token())
        |> Ecto.Changeset.put_change(:unsubscribe_token, token())
        |> Repo.insert()

      subscriber ->
        {:ok, subscriber}
    end
  end

  def change_subscriber(%Subscriber{} = subscriber, attrs \\ %{}) do
    Subscriber.changeset(subscriber, attrs)
  end

  def confirm_subscriber(token) when is_binary(token) do
    case Repo.get_by(Subscriber, confirmation_token: token) do
      nil ->
        {:error, :not_found}

      %Subscriber{confirmed_at: nil} = subscriber ->
        subscriber
        |> Ecto.Changeset.change(confirmed_at: now())
        |> Repo.update()

      subscriber ->
        {:ok, subscriber}
    end
  end

  def unsubscribe(token) when is_binary(token) do
    case Repo.get_by(Subscriber, unsubscribe_token: token) do
      nil -> {:error, :not_found}
      subscriber -> Repo.delete(subscriber)
    end
  end

  def list_confirmed_subscribers(locale \\ nil) do
    query =
      from s in Subscriber,
        where: not is_nil(s.confirmed_at),
        order_by: [asc: s.inserted_at]

    query = if locale, do: where(query, [s], s.locale == ^locale), else: query
    Repo.all(query)
  end

  ## Deliveries

  def delivery_exists?(%Subscriber{id: subscriber_id}, %Topic{id: topic_id}) do
    Repo.exists?(
      from d in Delivery,
        where: d.subscriber_id == ^subscriber_id and d.topic_id == ^topic_id
    )
  end

  def record_delivery(%Subscriber{id: subscriber_id}, %Topic{id: topic_id}) do
    %Delivery{subscriber_id: subscriber_id, topic_id: topic_id}
    |> Delivery.changeset(%{sent_at: now()})
    |> Repo.insert()
  end

  ## AI Settings

  def get_ai_setting do
    case Repo.get_by(AISetting, key: "default") do
      nil ->
        ai_env = Application.get_env(:one_topic, :ai_brief, [])

        %AISetting{
          key: "default",
          base_url: Keyword.get(ai_env, :base_url) || AISetting.default_base_url(),
          model: Keyword.get(ai_env, :model) || AISetting.default_model()
        }

      setting ->
        setting
    end
  end

  def change_ai_setting(%AISetting{} = setting, attrs \\ %{}) do
    AISetting.changeset(setting, attrs)
  end

  def save_ai_setting(attrs) do
    setting = get_ai_setting()

    setting
    |> AISetting.changeset(attrs)
    |> Ecto.Changeset.put_change(:key, "default")
    |> Repo.insert_or_update()
  end

  defp normalize_email(email) do
    (email || "")
    |> to_string()
    |> String.trim()
    |> String.downcase()
  end

  defp token do
    :crypto.strong_rand_bytes(32)
    |> Base.url_encode64(padding: false)
  end

  defp now, do: DateTime.utc_now() |> DateTime.truncate(:second)
end

defmodule OneTopic.News do
  @moduledoc """
  The news briefs context: daily topics, glossary terms, and subscribers.
  """

  import Ecto.Query, warn: false

  alias OneTopic.Repo
  alias OneTopic.News.{Article, Delivery, GlossaryTerm, Source, Subscriber, Topic}

  def categories, do: Topic.categories()
  def levels, do: Topic.levels()

  ## Topics

  def list_topics do
    Topic
    |> order_by([t], desc: t.published_on, desc: t.inserted_at)
    |> preload(:glossary_terms)
    |> Repo.all()
  end

  def list_published_topics(take \\ nil) do
    query =
      from t in Topic,
        where: t.status == :published,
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

  def get_today_topic do
    today = Date.utc_today()

    Repo.one(
      from t in Topic,
        where: t.status == :published and t.published_on <= ^today,
        order_by: [desc: t.published_on, desc: t.inserted_at],
        limit: 1,
        preload: [:glossary_terms]
    )
  end

  def get_previous_topic(%Topic{published_on: date}) do
    Repo.one(
      from t in Topic,
        where: t.status == :published and t.published_on < ^date,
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

  def list_candidate_articles(take \\ 50) do
    cutoff = DateTime.utc_now() |> DateTime.add(-48, :hour) |> DateTime.truncate(:second)

    Repo.all(
      from a in Article,
        where: a.status == :new and a.fetched_at >= ^cutoff,
        order_by: [desc: a.fetched_at],
        limit: ^take,
        preload: [:source]
    )
  end

  def get_article!(id) do
    Repo.get!(Article, id)
    |> Repo.preload(:source)
  end

  def create_article(%Source{} = source, attrs) do
    %Article{source_id: source.id}
    |> Article.changeset(attrs)
    |> Repo.insert(on_conflict: :nothing, conflict_target: :url)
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

  ## Subscribers

  def subscribe(email) do
    email = normalize_email(email)

    case Repo.get_by(Subscriber, email: email) do
      nil ->
        %Subscriber{}
        |> Subscriber.changeset(%{
          email: email,
          confirmation_token: token(),
          unsubscribe_token: token()
        })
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
        |> Subscriber.changeset(%{confirmed_at: now()})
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

  def list_confirmed_subscribers do
    Repo.all(
      from s in Subscriber,
        where: not is_nil(s.confirmed_at),
        order_by: [asc: s.inserted_at]
    )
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

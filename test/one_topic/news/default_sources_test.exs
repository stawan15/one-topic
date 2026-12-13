defmodule OneTopic.News.DefaultSourcesTest do
  use OneTopic.DataCase, async: true

  alias OneTopic.News
  alias OneTopic.News.DefaultSources

  test "seed!/0 inserts all curated RSS sources idempotently" do
    expected = length(DefaultSources.all())
    assert expected >= 30

    assert DefaultSources.seed!() == expected
    assert length(News.list_active_sources()) == expected

    # Second run inserts zero duplicates
    assert DefaultSources.seed!() == 0
    assert length(News.list_active_sources()) == expected
  end
end

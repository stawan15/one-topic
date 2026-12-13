defmodule OneTopic.NewsletterTest do
  use OneTopic.DataCase, async: true

  import OneTopic.NewsFixtures
  import Swoosh.TestAssertions

  alias OneTopic.Newsletter

  test "deliver_confirmation sends a confirmation link" do
    subscriber = subscriber_fixture()

    assert {:ok, _email} = Newsletter.deliver_confirmation(subscriber)

    assert_email_sent(fn email ->
      assert email.subject == "Confirm your One Topic subscription"

      assert Enum.any?(email.to, fn {_name, address} -> address == subscriber.email end)
      assert email.html_body =~ "/confirm/#{subscriber.confirmation_token}"
    end)
  end

  test "send_daily sends once per subscriber and topic" do
    topic = topic_fixture()
    _subscriber = subscriber_fixture(%{confirmed: true})

    assert {:ok, %{sent: 1, already_sent: 0}} = Newsletter.send_daily(topic)
    assert {:ok, %{sent: 0, already_sent: 1}} = Newsletter.send_daily(topic)
  end
end

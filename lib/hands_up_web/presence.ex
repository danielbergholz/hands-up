defmodule HandsUpWeb.Presence do
  @moduledoc "Tracks connected audience views for each event."

  use Phoenix.Presence, otp_app: :hands_up, pubsub_server: HandsUp.PubSub
end

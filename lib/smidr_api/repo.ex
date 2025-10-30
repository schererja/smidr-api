defmodule SmidrApi.Repo do
  use Ecto.Repo,
    otp_app: :smidr_api,
    adapter: Ecto.Adapters.Postgres
end

defmodule CapaoApi.Repo do
  use Ecto.Repo,
    otp_app: :capao_api,
    adapter: Ecto.Adapters.Postgres
end

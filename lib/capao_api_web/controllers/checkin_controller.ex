defmodule CapaoApiWeb.CheckinController do
  use CapaoApiWeb, :controller

  alias CapaoApi.Game
  alias CapaoApi.Auth.Guardian

  @doc """
  POST /api/checkins

  Creates a check-in at a location.

  Body:
  {
    "location_id": "uuid",
    "photo_url": "optional url"
  }
  """
  def create(conn, %{"location_id" => location_id} = params) do
    user = Guardian.Plug.current_resource(conn)

    case Game.checkin(user.id, location_id, params) do
      {:ok, checkin} ->
        checkin = Repo.preload(checkin, :location)

        conn
        |> put_status(:created)
        |> json(%{
          checkin: checkin_json(checkin),
          message: "Check-in successful! +#{checkin.points_earned} points"
        })

      {:error, :cooldown_active} ->
        conn
        |> put_status(:unprocessable_entity)
        |> json(%{error: "You can only check-in once every 24 hours at this location"})

      {:error, changeset} ->
        conn
        |> put_status(:unprocessable_entity)
        |> json(%{errors: translate_errors(changeset)})
    end
  end

  def create(conn, _params) do
    conn
    |> put_status(:bad_request)
    |> json(%{error: "location_id is required"})
  end

  @doc """
  GET /api/checkins

  Lists current user's checkins.
  """
  def index(conn, _params) do
    user = Guardian.Plug.current_resource(conn)
    checkins = Game.list_user_checkins(user.id)

    json(conn, %{
      checkins: Enum.map(checkins, &checkin_json/1)
    })
  end

  @doc """
  GET /api/checkins/stats

  Gets current user's check-in statistics.
  """
  def stats(conn, _params) do
    user = Guardian.Plug.current_resource(conn)
    stats = Game.get_user_stats(user.id)

    json(conn, %{stats: stats})
  end

  # Private helpers

  defp checkin_json(checkin) do
    %{
      id: checkin.id,
      location: if(Ecto.assoc_loaded?(checkin.location), do: location_summary(checkin.location), else: nil),
      points_earned: checkin.points_earned,
      photo_url: checkin.photo_url,
      checkin_timestamp: checkin.checkin_timestamp
    }
  end

  defp location_summary(location) do
    %{
      id: location.id,
      name: location.name,
      category: location.category,
      image_url: location.image_url
    }
  end

  defp translate_errors(changeset) do
    Ecto.Changeset.traverse_errors(changeset, fn {msg, opts} ->
      Enum.reduce(opts, msg, fn {key, value}, acc ->
        String.replace(acc, "%{#{key}}", to_string(value))
      end)
    end)
  end

  # Need to import Repo
  alias CapaoApi.Repo
end

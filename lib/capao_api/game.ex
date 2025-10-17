defmodule CapaoApi.Game do
  @moduledoc """
  The Game context for locations, checkins, and badges.
  """

  import Ecto.Query, warn: false
  alias CapaoApi.Repo
  alias CapaoApi.Game.{Location, Checkin, Badge, UserBadge}
  alias CapaoApi.Accounts.User

  # ============================================================================
  # LOCATIONS
  # ============================================================================

  @doc """
  Lists all locations.
  """
  def list_locations do
    Repo.all(Location)
  end

  @doc """
  Gets nearby locations within a radius (meters).
  Uses Haversine formula for distance calculation.
  """
  def get_nearby_locations(user_lat, user_lon, radius_meters \\ 1000) do
    # Convert radius from meters to degrees (approximate)
    # 1 degree ≈ 111km at equator
    radius_degrees = radius_meters / 111_000

    Location
    |> where([l],
      fragment("
        (6371000 * acos(
          cos(radians(?)) *
          cos(radians(?)) *
          cos(radians(?) - radians(?)) +
          sin(radians(?)) *
          sin(radians(?))
        )) <= ?",
        ^user_lat, l.latitude, l.longitude, ^user_lon, ^user_lat, l.latitude, ^radius_meters
      )
    )
    |> Repo.all()
  end

  @doc """
  Gets a single location.
  """
  def get_location!(id), do: Repo.get!(Location, id)

  @doc """
  Creates a location.
  """
  def create_location(attrs \\ %{}) do
    %Location{}
    |> Location.changeset(attrs)
    |> Repo.insert()
  end

  @doc """
  Updates a location.
  """
  def update_location(%Location{} = location, attrs) do
    location
    |> Location.changeset(attrs)
    |> Repo.update()
  end

  # ============================================================================
  # CHECKINS
  # ============================================================================

  @doc """
  Gets user's checkin history.
  """
  def list_user_checkins(user_id) do
    Checkin
    |> where([c], c.user_id == ^user_id)
    |> order_by([c], desc: c.checkin_timestamp)
    |> preload(:location)
    |> Repo.all()
  end

  @doc """
  Checks if user can check-in at a location (24h cooldown).
  """
  def can_checkin?(user_id, location_id) do
    query = """
    SELECT can_checkin($1::uuid, $2::uuid) AS can_checkin
    """

    case Repo.query(query, [Ecto.UUID.dump!(user_id), Ecto.UUID.dump!(location_id)]) do
      {:ok, %{rows: [[can_checkin]]}} -> can_checkin
      _ -> false
    end
  end

  @doc """
  Performs a check-in at a location.
  """
  def checkin(user_id, location_id, attrs \\ %{}) do
    with true <- can_checkin?(user_id, location_id),
         {:ok, location} <- {:ok, get_location!(location_id)} do
      attrs = Map.merge(attrs, %{
        user_id: user_id,
        location_id: location_id,
        points_earned: location.points_reward
      })

      %Checkin{}
      |> Checkin.changeset(attrs)
      |> Repo.insert()
    else
      false -> {:error, :cooldown_active}
      error -> error
    end
  end

  @doc """
  Gets checkin statistics for a user.
  """
  def get_user_stats(user_id) do
    total_checkins =
      Checkin
      |> where([c], c.user_id == ^user_id)
      |> Repo.aggregate(:count, :id)

    total_points =
      Checkin
      |> where([c], c.user_id == ^user_id)
      |> Repo.aggregate(:sum, :points_earned) || 0

    unique_locations =
      Checkin
      |> where([c], c.user_id == ^user_id)
      |> distinct([c], c.location_id)
      |> Repo.aggregate(:count, :location_id)

    %{
      total_checkins: total_checkins,
      total_points: total_points,
      unique_locations: unique_locations
    }
  end

  # ============================================================================
  # BADGES
  # ============================================================================

  @doc """
  Lists all badges.
  """
  def list_badges do
    Repo.all(Badge)
  end

  @doc """
  Gets user's unlocked badges.
  """
  def list_user_badges(user_id) do
    UserBadge
    |> where([ub], ub.user_id == ^user_id)
    |> preload(:badge)
    |> Repo.all()
    |> Enum.map(& &1.badge)
  end

  @doc """
  Unlocks a badge for a user.
  """
  def unlock_badge(user_id, badge_id) do
    %UserBadge{}
    |> UserBadge.changeset(%{user_id: user_id, badge_id: badge_id})
    |> Repo.insert()
  end
end

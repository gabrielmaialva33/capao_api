defmodule CapaoApiWeb.LocationController do
  use CapaoApiWeb, :controller

  alias CapaoApi.Game

  @doc """
  GET /api/locations

  Lists all locations or nearby locations if lat/lon provided.

  Query params:
  - lat: Latitude
  - lon: Longitude
  - radius: Radius in meters (default: 1000)
  """
  def index(conn, %{"lat" => lat, "lon" => lon} = params) do
    radius = Map.get(params, "radius", "1000") |> String.to_integer()

    {lat_float, _} = Float.parse(lat)
    {lon_float, _} = Float.parse(lon)

    locations = Game.get_nearby_locations(lat_float, lon_float, radius)

    json(conn, %{
      locations: Enum.map(locations, &location_json/1)
    })
  end

  def index(conn, _params) do
    locations = Game.list_locations()

    json(conn, %{
      locations: Enum.map(locations, &location_json/1)
    })
  end

  @doc """
  GET /api/locations/:id

  Gets a single location by ID.
  """
  def show(conn, %{"id" => id}) do
    location = Game.get_location!(id)

    json(conn, %{
      location: location_json(location)
    })
  end

  # Private helpers

  defp location_json(location) do
    %{
      id: location.id,
      name: location.name,
      description: location.description,
      latitude: location.latitude,
      longitude: location.longitude,
      category: location.category,
      address: location.address,
      image_url: location.image_url,
      points_reward: location.points_reward,
      ai_enhanced_description: location.ai_enhanced_description,
      cultural_context: location.cultural_context,
      historical_facts: location.historical_facts,
      visitor_tips: location.visitor_tips,
      confidence_score: location.confidence_score,
      created_at: location.inserted_at,
      updated_at: location.updated_at
    }
  end
end

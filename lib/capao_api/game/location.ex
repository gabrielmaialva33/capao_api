defmodule CapaoApi.Game.Location do
  @moduledoc """
  Location schema for points of interest (POI).

  Stores cultural tourism locations with geographic coordinates using PostGIS
  for efficient spatial queries. Includes AI-enhanced fields for enriched
  location information.
  """

  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id

  schema "locations" do
    field :name, :string
    field :description, :string
    field :latitude, :decimal
    field :longitude, :decimal
    field :category, :string
    field :address, :string
    field :image_url, :string
    field :points_reward, :integer, default: 100

    # PostGIS geometry field
    field :geom, Geo.PostGIS.Geometry

    # AI-enhanced fields
    field :ai_refined_coordinates, Geo.PostGIS.Geometry
    field :confidence_score, :decimal
    field :cultural_context, :string
    field :historical_facts, :map
    field :visitor_tips, :map
    field :last_ai_update, :utc_datetime
    field :ai_enhanced_description, :string

    # Associations
    has_many :checkins, CapaoApi.Game.Checkin

    timestamps(type: :utc_datetime)
  end

  @doc """
  Changeset for creating or updating a location.
  The geom field is automatically set by database trigger.
  """
  def changeset(location, attrs) do
    location
    |> cast(attrs, [
      :name,
      :description,
      :latitude,
      :longitude,
      :category,
      :address,
      :image_url,
      :points_reward
    ])
    |> validate_required([:name, :description, :latitude, :longitude, :category, :address])
    |> validate_number(:latitude, greater_than_or_equal_to: -90, less_than_or_equal_to: 90)
    |> validate_number(:longitude, greater_than_or_equal_to: -180, less_than_or_equal_to: 180)
    |> validate_number(:points_reward, greater_than_or_equal_to: 0)
    |> validate_inclusion(:category, [
      "historical",
      "cultural",
      "nature",
      "entertainment",
      "food",
      "shopping",
      "other"
    ])
  end

  @doc """
  Changeset for updating AI-enhanced fields.
  Used when background jobs enrich location data.
  """
  def ai_enhancement_changeset(location, attrs) do
    location
    |> cast(attrs, [
      :ai_refined_coordinates,
      :confidence_score,
      :cultural_context,
      :historical_facts,
      :visitor_tips,
      :last_ai_update,
      :ai_enhanced_description
    ])
    |> validate_number(:confidence_score,
      greater_than_or_equal_to: Decimal.new("0"),
      less_than_or_equal_to: Decimal.new("1")
    )
  end
end

defmodule CapaoApi.Game.Badge do
  @moduledoc """
  Badge schema for achievement badges.

  Defines achievement badges that users can unlock based on various conditions
  such as total check-ins, points earned, or visiting specific categories.
  """

  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id

  schema "badges" do
    field :name, :string
    field :description, :string
    field :icon_url, :string
    field :condition_type, :string
    field :condition_value, :integer

    # Associations
    many_to_many :users, CapaoApi.Accounts.User, join_through: CapaoApi.Game.UserBadge

    timestamps(type: :utc_datetime)
  end

  @doc """
  Changeset for creating or updating a badge.
  """
  def changeset(badge, attrs) do
    badge
    |> cast(attrs, [:name, :description, :icon_url, :condition_type, :condition_value])
    |> validate_required([:name, :description, :icon_url, :condition_type, :condition_value])
    |> validate_number(:condition_value, greater_than_or_equal_to: 0)
    |> validate_inclusion(:condition_type, [
      "total_checkins",
      "total_points",
      "visit_category",
      "consecutive_days",
      "location_explorer",
      "early_adopter"
    ])
    |> unique_constraint(:name)
  end
end

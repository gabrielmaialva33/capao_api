defmodule CapaoApi.Game.Checkin do
  @moduledoc """
  Checkin schema for the TimescaleDB hypertable.

  Records user check-ins at locations with automatic time-series partitioning.
  The checkin_timestamp serves as the partition key for efficient time-based queries.
  """

  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id

  schema "checkins" do
    field :points_earned, :integer
    field :photo_url, :string
    field :checkin_timestamp, :utc_datetime

    # Associations
    belongs_to :user, CapaoApi.Accounts.User
    belongs_to :location, CapaoApi.Game.Location
  end

  @doc """
  Changeset for creating a new check-in.
  Automatically sets checkin_timestamp to current time if not provided.
  """
  def changeset(checkin, attrs) do
    checkin
    |> cast(attrs, [:user_id, :location_id, :points_earned, :photo_url, :checkin_timestamp])
    |> validate_required([:user_id, :location_id, :points_earned])
    |> validate_number(:points_earned, greater_than_or_equal_to: 0)
    |> foreign_key_constraint(:user_id)
    |> foreign_key_constraint(:location_id)
    |> put_checkin_timestamp()
  end

  defp put_checkin_timestamp(changeset) do
    case get_change(changeset, :checkin_timestamp) do
      nil -> put_change(changeset, :checkin_timestamp, DateTime.utc_now())
      _timestamp -> changeset
    end
  end
end

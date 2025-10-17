defmodule CapaoApi.Accounts.User do
  @moduledoc """
  User schema synchronized with Firebase Authentication.

  Stores user profile information and game progress including points,
  level, and badges. The firebase_uid field links to Firebase Auth.
  """

  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id

  schema "users" do
    field :firebase_uid, :string
    field :username, :string
    field :email, :string
    field :avatar_url, :string
    field :total_points, :integer, default: 0
    field :level, :integer, default: 1

    # Associations
    has_many :checkins, CapaoApi.Game.Checkin
    many_to_many :badges, CapaoApi.Game.Badge, join_through: CapaoApi.Game.UserBadge

    timestamps(type: :utc_datetime)
  end

  @doc """
  Changeset for creating a new user from Firebase authentication.
  """
  def registration_changeset(user, attrs) do
    user
    |> cast(attrs, [:firebase_uid, :username, :email, :avatar_url])
    |> validate_required([:firebase_uid, :username, :email])
    |> validate_format(:email, ~r/@/)
    |> validate_length(:username, min: 3, max: 50)
    |> unique_constraint(:firebase_uid)
    |> unique_constraint(:username)
    |> unique_constraint(:email)
  end

  @doc """
  Changeset for updating user profile information.
  """
  def update_changeset(user, attrs) do
    user
    |> cast(attrs, [:username, :avatar_url])
    |> validate_length(:username, min: 3, max: 50)
    |> unique_constraint(:username)
  end

  @doc """
  Changeset for updating user points and level.
  This is handled automatically by database triggers.
  """
  def points_changeset(user, attrs) do
    user
    |> cast(attrs, [:total_points, :level])
    |> validate_number(:total_points, greater_than_or_equal_to: 0)
    |> validate_number(:level, greater_than_or_equal_to: 1, less_than_or_equal_to: 100)
  end
end

defmodule CapaoApi.Game.UserBadge do
  @moduledoc """
  UserBadge schema for tracking user badge unlocks.

  Junction table between users and badges, recording when each badge
  was unlocked by each user.
  """

  use Ecto.Schema
  import Ecto.Changeset

  @primary_key false
  @foreign_key_type :binary_id

  schema "user_badges" do
    belongs_to :user, CapaoApi.Accounts.User, primary_key: true
    belongs_to :badge, CapaoApi.Game.Badge, primary_key: true
    field :unlocked_at, :utc_datetime
  end

  @doc """
  Changeset for unlocking a badge for a user.
  Automatically sets unlocked_at to current time if not provided.
  """
  def changeset(user_badge, attrs) do
    user_badge
    |> cast(attrs, [:user_id, :badge_id, :unlocked_at])
    |> validate_required([:user_id, :badge_id])
    |> foreign_key_constraint(:user_id)
    |> foreign_key_constraint(:badge_id)
    |> unique_constraint([:user_id, :badge_id], name: :user_badges_pkey)
    |> put_unlocked_at()
  end

  defp put_unlocked_at(changeset) do
    case get_change(changeset, :unlocked_at) do
      nil -> put_change(changeset, :unlocked_at, DateTime.utc_now())
      _timestamp -> changeset
    end
  end
end

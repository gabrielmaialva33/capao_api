defmodule CapaoApiWeb.UserController do
  use CapaoApiWeb, :controller

  alias CapaoApi.Accounts
  alias CapaoApi.Game
  alias CapaoApi.Auth.Guardian

  @doc """
  GET /api/users/me

  Gets current user's profile with stats.
  """
  def me(conn, _params) do
    user = Guardian.Plug.current_resource(conn)
    stats = Game.get_user_stats(user.id)
    badges = Game.list_user_badges(user.id)
    {:ok, rank} = Accounts.get_user_rank(user)

    json(conn, %{
      user: user_profile_json(user, stats, rank, badges)
    })
  end

  @doc """
  PUT /api/users/me

  Updates current user's profile.
  """
  def update(conn, params) do
    user = Guardian.Plug.current_resource(conn)

    case Accounts.update_user(user, params) do
      {:ok, updated_user} ->
        json(conn, %{
          user: user_json(updated_user),
          message: "Profile updated successfully"
        })

      {:error, changeset} ->
        conn
        |> put_status(:unprocessable_entity)
        |> json(%{errors: translate_errors(changeset)})
    end
  end

  @doc """
  GET /api/users/leaderboard

  Gets top users by points.
  """
  def leaderboard(conn, params) do
    limit = Map.get(params, "limit", "100") |> String.to_integer() |> min(100)
    users = Accounts.list_leaderboard(limit)

    json(conn, %{
      leaderboard: Enum.with_index(users, 1)
                   |> Enum.map(fn {user, rank} ->
                     user_leaderboard_json(user, rank)
                   end)
    })
  end

  # Private helpers

  defp user_json(user) do
    %{
      id: user.id,
      username: user.username,
      email: user.email,
      avatar_url: user.avatar_url,
      total_points: user.total_points,
      level: user.level,
      created_at: user.inserted_at
    }
  end

  defp user_profile_json(user, stats, rank, badges) do
    Map.merge(user_json(user), %{
      rank: rank,
      stats: stats,
      badges: Enum.map(badges, &badge_json/1)
    })
  end

  defp user_leaderboard_json(user, rank) do
    %{
      rank: rank,
      id: user.id,
      username: user.username,
      avatar_url: user.avatar_url,
      total_points: user.total_points,
      level: user.level
    }
  end

  defp badge_json(badge) do
    %{
      id: badge.id,
      name: badge.name,
      description: badge.description,
      icon_url: badge.icon_url
    }
  end

  defp translate_errors(changeset) do
    Ecto.Changeset.traverse_errors(changeset, fn {msg, opts} ->
      Enum.reduce(opts, msg, fn {key, value}, acc ->
        String.replace(acc, "%{#{key}}", to_string(value))
      end)
    end)
  end
end

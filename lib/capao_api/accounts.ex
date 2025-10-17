defmodule CapaoApi.Accounts do
  @moduledoc """
  The Accounts context for user management.

  Handles user creation, retrieval, and updates synchronized with Firebase Authentication.
  """

  import Ecto.Query, warn: false
  alias CapaoApi.Repo
  alias CapaoApi.Accounts.User

  @doc """
  Gets a user by UUID.

  ## Examples

      iex> get_user("550e8400-e29b-41d4-a716-446655440000")
      %User{}

      iex> get_user("00000000-0000-0000-0000-000000000000")
      nil

  """
  def get_user(id) do
    Repo.get(User, id)
  end

  @doc """
  Gets a user by Firebase UID.

  ## Examples

      iex> get_user_by_firebase_uid("firebase_uid_123")
      %User{}

      iex> get_user_by_firebase_uid("non_existent")
      nil

  """
  def get_user_by_firebase_uid(firebase_uid) do
    Repo.get_by(User, firebase_uid: firebase_uid)
  end

  @doc """
  Creates or updates a user from Firebase authentication data.

  If a user with the given firebase_uid already exists, returns that user.
  Otherwise, creates a new user.

  ## Examples

      iex> find_or_create_from_firebase(%{firebase_uid: "firebase_123", email: "user@example.com", username: "user123"})
      {:ok, %User{}}

      iex> find_or_create_from_firebase(%{firebase_uid: "firebase_123", email: "invalid"})
      {:error, %Ecto.Changeset{}}

  """
  def find_or_create_from_firebase(attrs) do
    case get_user_by_firebase_uid(attrs.firebase_uid) do
      nil ->
        create_user(attrs)

      user ->
        {:ok, user}
    end
  end

  @doc """
  Creates a new user.

  ## Examples

      iex> create_user(%{firebase_uid: "firebase_123", email: "user@example.com", username: "user123"})
      {:ok, %User{}}

      iex> create_user(%{firebase_uid: "firebase_123"})
      {:error, %Ecto.Changeset{}}

  """
  def create_user(attrs \\ %{}) do
    %User{}
    |> User.registration_changeset(attrs)
    |> Repo.insert()
  end

  @doc """
  Updates a user's profile information.

  ## Examples

      iex> update_user(user, %{username: "new_username"})
      {:ok, %User{}}

      iex> update_user(user, %{username: "a"})
      {:error, %Ecto.Changeset{}}

  """
  def update_user(%User{} = user, attrs) do
    user
    |> User.update_changeset(attrs)
    |> Repo.update()
  end

  @doc """
  Returns the list of top users for leaderboard.

  ## Examples

      iex> list_leaderboard(10)
      [%User{}, ...]

  """
  def list_leaderboard(limit \\ 100) do
    User
    |> order_by([u], desc: u.total_points)
    |> limit(^limit)
    |> Repo.all()
  end

  @doc """
  Gets a user's rank based on total points.

  ## Examples

      iex> get_user_rank(user)
      {:ok, 42}

  """
  def get_user_rank(%User{} = user) do
    rank =
      User
      |> where([u], u.total_points > ^user.total_points)
      |> Repo.aggregate(:count, :id)

    {:ok, rank + 1}
  end
end

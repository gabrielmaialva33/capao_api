defmodule CapaoApiWeb.AuthController do
  @moduledoc """
  Authentication controller for Firebase proxy authentication.

  Handles login, logout, and token refresh operations.
  """

  use CapaoApiWeb, :controller

  alias CapaoApi.Accounts
  alias CapaoApi.Auth.{Firebase, Guardian}

  require Logger

  @doc """
  POST /api/auth/login

  Accepts a Firebase ID token, verifies it, and returns a Guardian JWT.

  ## Request Body
  ```json
  {
    "firebase_token": "eyJhbGciOiJSUzI1NiIsImtpZCI6..."
  }
  ```

  ## Response
  ```json
  {
    "access_token": "eyJhbGciOiJIUzI1NiIsInR5cCI6...",
    "refresh_token": "eyJhbGciOiJIUzI1NiIsInR5cCI6...",
    "token_type": "Bearer",
    "user": {
      "id": "uuid",
      "username": "user123",
      "email": "user@example.com",
      "total_points": 0,
      "level": 1
    }
  }
  ```
  """
  def login(conn, %{"firebase_token" => firebase_token}) do
    with {:ok, firebase_claims} <- Firebase.verify_token(firebase_token),
         user_info <- Firebase.extract_user_info(firebase_claims),
         {:ok, user} <- Accounts.find_or_create_from_firebase(user_info),
         {:ok, tokens} <- Guardian.generate_tokens(user) do
      conn
      |> put_status(:ok)
      |> json(%{
        access_token: tokens.access_token,
        refresh_token: tokens.refresh_token,
        token_type: tokens.token_type,
        user: user_json(user)
      })
    else
      {:error, :invalid_token} ->
        conn
        |> put_status(:unauthorized)
        |> json(%{error: "Invalid Firebase token"})

      {:error, :token_expired} ->
        conn
        |> put_status(:unauthorized)
        |> json(%{error: "Firebase token expired"})

      {:error, reason} ->
        Logger.error("Login failed: #{inspect(reason)}")

        conn
        |> put_status(:internal_server_error)
        |> json(%{error: "Authentication failed"})
    end
  end

  def login(conn, _params) do
    conn
    |> put_status(:bad_request)
    |> json(%{error: "firebase_token is required"})
  end

  @doc """
  POST /api/auth/refresh

  Refreshes an access token using a valid refresh token.

  ## Request Body
  ```json
  {
    "refresh_token": "eyJhbGciOiJIUzI1NiIsInR5cCI6..."
  }
  ```
  """
  def refresh(conn, %{"refresh_token" => refresh_token}) do
    case Guardian.refresh_access_token(refresh_token) do
      {:ok, new_access_token} ->
        conn
        |> put_status(:ok)
        |> json(%{
          access_token: new_access_token,
          token_type: "Bearer"
        })

      {:error, reason} ->
        Logger.error("Token refresh failed: #{inspect(reason)}")

        conn
        |> put_status(:unauthorized)
        |> json(%{error: "Invalid refresh token"})
    end
  end

  def refresh(conn, _params) do
    conn
    |> put_status(:bad_request)
    |> json(%{error: "refresh_token is required"})
  end

  @doc """
  POST /api/auth/logout

  Revokes the current access token (Guardian handles this).
  """
  def logout(conn, _params) do
    # Guardian.Plug.sign_out will revoke the token
    conn
    |> Guardian.Plug.sign_out()
    |> put_status(:ok)
    |> json(%{message: "Logged out successfully"})
  end

  # Private helpers

  defp user_json(user) do
    %{
      id: user.id,
      firebase_uid: user.firebase_uid,
      username: user.username,
      email: user.email,
      avatar_url: user.avatar_url,
      total_points: user.total_points,
      level: user.level,
      created_at: user.inserted_at,
      updated_at: user.updated_at
    }
  end
end

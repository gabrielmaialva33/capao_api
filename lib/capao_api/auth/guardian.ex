defmodule CapaoApi.Auth.Guardian do
  @moduledoc """
  Guardian implementation for JWT token management.

  Handles encoding and decoding of JWT tokens issued after Firebase authentication.
  The subject (sub) of the token is the user's internal UUID, not the Firebase UID.
  """

  use Guardian, otp_app: :capao_api

  alias CapaoApi.Accounts
  alias CapaoApi.Accounts.User

  @doc """
  Encodes the user's UUID into the JWT subject (sub).
  """
  def subject_for_token(%User{} = user, _claims) do
    {:ok, to_string(user.id)}
  end

  def subject_for_token(_, _) do
    {:error, :invalid_resource}
  end

  @doc """
  Decodes the JWT subject and fetches the corresponding user.
  """
  def resource_from_claims(%{"sub" => user_id}) do
    case Accounts.get_user(user_id) do
      nil -> {:error, :user_not_found}
      user -> {:ok, user}
    end
  end

  def resource_from_claims(_claims) do
    {:error, :invalid_claims}
  end

  @doc """
  Generates both access and refresh tokens for a user.
  """
  def generate_tokens(user) do
    with {:ok, access_token, _claims} <- encode_and_sign(user, %{}, token_type: "access"),
         {:ok, refresh_token, _claims} <- encode_and_sign(user, %{}, token_type: "refresh") do
      {:ok,
       %{
         access_token: access_token,
         refresh_token: refresh_token,
         token_type: "Bearer"
       }}
    end
  end

  @doc """
  Refreshes an access token using a valid refresh token.
  """
  def refresh_access_token(refresh_token) do
    with {:ok, _old_stuff, {new_access_token, _new_claims}} <-
           exchange(refresh_token, "refresh", "access") do
      {:ok, new_access_token}
    end
  end
end

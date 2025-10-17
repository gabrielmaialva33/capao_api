defmodule CapaoApiWeb.Auth.ErrorHandler do
  @moduledoc """
  Error handler for Guardian authentication failures.

  Returns JSON error responses for authentication and authorization errors.
  """

  import Plug.Conn
  import Phoenix.Controller, only: [json: 2]

  @behaviour Guardian.Plug.ErrorHandler

  @impl Guardian.Plug.ErrorHandler
  def auth_error(conn, {type, _reason}, _opts) do
    body = error_message(type)

    conn
    |> put_status(error_status(type))
    |> json(body)
  end

  defp error_status(:invalid_token), do: :unauthorized
  defp error_status(:token_expired), do: :unauthorized
  defp error_status(:unauthenticated), do: :unauthorized
  defp error_status(:no_resource_found), do: :unauthorized
  defp error_status(_type), do: :unauthorized

  defp error_message(:invalid_token), do: %{error: "Invalid token"}
  defp error_message(:token_expired), do: %{error: "Token expired"}
  defp error_message(:unauthenticated), do: %{error: "Not authenticated"}
  defp error_message(:no_resource_found), do: %{error: "User not found"}
  defp error_message(_type), do: %{error: "Authentication failed"}
end

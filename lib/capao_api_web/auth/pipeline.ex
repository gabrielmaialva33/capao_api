defmodule CapaoApiWeb.Auth.Pipeline do
  @moduledoc """
  Guardian pipeline for JWT authentication.

  Verifies JWT tokens in the Authorization header and loads the user into the connection.
  """

  use Guardian.Plug.Pipeline,
    otp_app: :capao_api,
    module: CapaoApi.Auth.Guardian,
    error_handler: CapaoApiWeb.Auth.ErrorHandler

  # Verify the session cookie
  plug Guardian.Plug.VerifySession, claims: %{"typ" => "access"}

  # Verify the Authorization header (Bearer token)
  plug Guardian.Plug.VerifyHeader, claims: %{"typ" => "access"}, scheme: "Bearer"

  # Load the user if either the session or header is valid
  plug Guardian.Plug.LoadResource, allow_blank: true
end

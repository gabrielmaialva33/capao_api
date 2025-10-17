defmodule CapaoApi.Auth.Firebase do
  @moduledoc """
  Firebase ID token verification.

  Validates Firebase ID tokens sent from the frontend and extracts user information.
  Uses Jose library for JWT verification against Firebase's public keys.
  """

  require Logger

  @firebase_project_id System.get_env("FIREBASE_PROJECT_ID") || "capao-do-tesouro"
  @google_certs_url "https://www.googleapis.com/robot/v1/metadata/x509/securetoken@system.gserviceaccount.com"

  @doc """
  Verifies a Firebase ID token and returns the user claims if valid.

  ## Examples

      iex> verify_token("valid_firebase_token")
      {:ok, %{"sub" => "firebase_uid", "email" => "user@example.com", ...}}

      iex> verify_token("invalid_token")
      {:error, :invalid_token}

  """
  def verify_token(id_token) when is_binary(id_token) do
    with {:ok, keys} <- fetch_public_keys(),
         {:ok, claims} <- verify_signature(id_token, keys),
         :ok <- validate_claims(claims) do
      {:ok, claims}
    else
      {:error, reason} -> {:error, reason}
      error -> {:error, error}
    end
  end

  def verify_token(_), do: {:error, :invalid_token_format}

  @doc """
  Extracts user information from verified Firebase claims.

  Returns a map with user data ready for account creation/update.
  """
  def extract_user_info(claims) do
    %{
      firebase_uid: claims["sub"] || claims["user_id"],
      email: claims["email"],
      username: generate_username(claims),
      avatar_url: claims["picture"]
    }
  end

  # Private functions

  defp fetch_public_keys do
    case Tesla.get(@google_certs_url) do
      {:ok, %{status: 200, body: body}} ->
        keys = Jason.decode!(body)
        {:ok, keys}

      {:ok, %{status: status}} ->
        Logger.error("Failed to fetch Firebase public keys: HTTP #{status}")
        {:error, :failed_to_fetch_keys}

      {:error, reason} ->
        Logger.error("Failed to fetch Firebase public keys: #{inspect(reason)}")
        {:error, :failed_to_fetch_keys}
    end
  end

  defp verify_signature(token, keys) do
    # Try each public key until one works
    Enum.reduce_while(keys, {:error, :no_matching_key}, fn {_kid, pem}, _acc ->
      case JOSE.JWT.verify(JOSE.JWK.from_pem(pem), token) do
        {true, jose_jwt, _jws} ->
          claims = jason_map(jose_jwt)
          {:halt, {:ok, claims}}

        {false, _, _} ->
          {:cont, {:error, :signature_verification_failed}}
      end
    end)
  end

  defp validate_claims(claims) do
    with :ok <- validate_issuer(claims),
         :ok <- validate_audience(claims),
         :ok <- validate_expiration(claims),
         :ok <- validate_issued_at(claims) do
      :ok
    end
  end

  defp validate_issuer(%{"iss" => issuer}) do
    expected = "https://securetoken.google.com/#{@firebase_project_id}"

    if issuer == expected do
      :ok
    else
      {:error, :invalid_issuer}
    end
  end

  defp validate_issuer(_), do: {:error, :missing_issuer}

  defp validate_audience(%{"aud" => audience}) do
    if audience == @firebase_project_id do
      :ok
    else
      {:error, :invalid_audience}
    end
  end

  defp validate_audience(_), do: {:error, :missing_audience}

  defp validate_expiration(%{"exp" => exp}) do
    current_time = System.system_time(:second)

    if exp > current_time do
      :ok
    else
      {:error, :token_expired}
    end
  end

  defp validate_expiration(_), do: {:error, :missing_expiration}

  defp validate_issued_at(%{"iat" => iat}) do
    current_time = System.system_time(:second)

    # Token should not be issued in the future
    if iat <= current_time do
      :ok
    else
      {:error, :invalid_issued_at}
    end
  end

  defp validate_issued_at(_), do: {:error, :missing_issued_at}

  defp generate_username(claims) do
    # Try to use name from claims, fallback to email prefix
    cond do
      claims["name"] -> slugify(claims["name"])
      claims["email"] -> claims["email"] |> String.split("@") |> List.first()
      true -> "user_#{:rand.uniform(999999)}"
    end
  end

  defp slugify(string) do
    string
    |> String.downcase()
    |> String.replace(~r/[^\w\s-]/, "")
    |> String.replace(~r/[-\s]+/, "_")
    |> String.slice(0..49)
  end

  defp jason_map(%JOSE.JWT{fields: fields}) do
    fields
  end
end

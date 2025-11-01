defmodule SmidrApi.Smidr.Client.HTTP do
  @moduledoc """
  HTTP client for communicating with smidr daemon REST API.
  Uses the Req library (already included in Phoenix).

  ## Configuration

      config :smidr_api, SmidrApi.Smidr.Client.HTTP,
        base_url: System.get_env("SMIDR_DAEMON_URL", "http://localhost:8080")
  """
  @behaviour SmidrApi.Smidr.Client

  require Logger

  @impl true
  def start_build(attrs) when is_map(attrs) do
    with {:ok, config} <- Map.fetch(attrs, "config"),
         {:ok, target} <- Map.fetch(attrs, "target"),
         {:ok, customer} <- Map.fetch(attrs, "customer") do
      body = %{
        config: config,
        target: target,
        customer: customer,
        env_vars: Map.get(attrs, "env_vars", %{})
      }

      case post("/api/v1/builds", body) do
        {:ok, %{status: 201, body: response}} ->
          {:ok, response}

        {:ok, %{status: 400, body: %{"error" => error}}} ->
          {:error, error}

        {:ok, %{status: status}} ->
          Logger.error("Unexpected status from smidr daemon: #{status}")
          {:error, :daemon_error}

        {:error, reason} ->
          Logger.error("Failed to start build: #{inspect(reason)}")
          {:error, :connection_failed}
      end
    else
      :error -> {:error, :missing_required_field}
    end
  end

  @impl true
  def get_build_status(build_id) when is_binary(build_id) do
    case get("/api/v1/builds/#{build_id}/status") do
      {:ok, %{status: 200, body: response}} ->
        {:ok, response}

      {:ok, %{status: 404}} ->
        {:error, :not_found}

      {:ok, %{status: status}} ->
        Logger.error("Unexpected status from smidr daemon: #{status}")
        {:error, :daemon_error}

      {:error, reason} ->
        Logger.error("Failed to get build status: #{inspect(reason)}")
        {:error, :connection_failed}
    end
  end

  @impl true
  def list_builds(opts) do
    params =
      opts
      |> Enum.reduce(%{}, fn
        {:states, states}, acc when is_list(states) ->
          Map.put(acc, :states, Enum.join(states, ","))

        {:limit, limit}, acc when is_integer(limit) ->
          Map.put(acc, :limit, limit)

        _, acc ->
          acc
      end)

    case get("/api/v1/builds", params) do
      {:ok, %{status: 200, body: %{"builds" => builds}}} ->
        {:ok, builds}

      {:ok, %{status: status}} ->
        Logger.error("Unexpected status from smidr daemon: #{status}")
        {:error, :daemon_error}

      {:error, reason} ->
        Logger.error("Failed to list builds: #{inspect(reason)}")
        {:error, :connection_failed}
    end
  end

  @impl true
  def list_artifacts(build_id) when is_binary(build_id) do
    case get("/api/v1/builds/#{build_id}/artifacts") do
      {:ok, %{status: 200, body: %{"artifacts" => artifacts}}} ->
        {:ok, artifacts}

      {:ok, %{status: 404}} ->
        {:error, :not_found}

      {:ok, %{status: status}} ->
        Logger.error("Unexpected status from smidr daemon: #{status}")
        {:error, :daemon_error}

      {:error, reason} ->
        Logger.error("Failed to list artifacts: #{inspect(reason)}")
        {:error, :connection_failed}
    end
  end

  @impl true
  def cancel_build(build_id) when is_binary(build_id) do
    case post("/api/v1/builds/#{build_id}/cancel", %{}) do
      {:ok, %{status: 200, body: response}} ->
        {:ok, response}

      {:ok, %{status: 404}} ->
        {:error, :not_found}

      {:ok, %{status: status}} ->
        Logger.error("Unexpected status from smidr daemon: #{status}")
        {:error, :daemon_error}

      {:error, reason} ->
        Logger.error("Failed to cancel build: #{inspect(reason)}")
        {:error, :connection_failed}
    end
  end

  @impl true
  def get_logs(build_id, _opts) when is_binary(build_id) do
    # HTTP client only supports snapshot mode
    # For follow mode, use gRPC or SSE
    params = %{}

    case get("/api/v1/builds/#{build_id}/logs", params) do
      {:ok, %{status: 200, body: %{"logs" => logs}}} ->
        {:ok, logs}

      {:ok, %{status: 404}} ->
        {:error, :not_found}

      {:ok, %{status: status}} ->
        Logger.error("Unexpected status from smidr daemon: #{status}")
        {:error, :daemon_error}

      {:error, reason} ->
        Logger.error("Failed to get logs: #{inspect(reason)}")
        {:error, :connection_failed}
    end
  end

  # Private helpers

  defp get(path, params \\ %{}) do
    request(:get, path, nil, params)
  end

  defp post(path, body) do
    request(:post, path, body, %{})
  end

  defp request(method, path, body, params) do
    base_url = get_base_url()
    url = base_url <> path

    opts = [
      method: method,
      url: url,
      json: body,
      params: params,
      receive_timeout: 30_000,
      retry: :transient,
      max_retries: 3
    ]

    case Req.request(opts) do
      {:ok, response} -> {:ok, response}
      {:error, exception} -> {:error, exception}
    end
  end

  defp get_base_url do
    Application.get_env(:smidr_api, __MODULE__)[:base_url] ||
      System.get_env("SMIDR_DAEMON_URL") ||
      "http://localhost:8080"
  end
end

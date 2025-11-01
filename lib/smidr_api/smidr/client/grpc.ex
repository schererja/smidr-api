defmodule SmidrApi.Smidr.Client.GRPC do
  @moduledoc """
  gRPC client for communicating with the smidr daemon using the proto service.

  All operations call the Smidr gRPC server defined in the provided proto.

  ## Configuration

      config :smidr_api, SmidrApi.Smidr.Client.GRPC,
        endpoint: System.get_env("SMIDR_GRPC_ENDPOINT") || "localhost:9090"
  """
  @behaviour SmidrApi.Smidr.Client

  require Logger

  alias SmidrApi.Smidr.V1.{
    StartBuildRequest,
    BuildStatusRequest,
    ListBuildsRequest,
    ListArtifactsRequest,
    CancelBuildRequest,
    StreamLogsRequest,
    BuildState
  }

  alias SmidrApi.Smidr.V1.Smidr, as: SmidrService

  @impl true
  def start_build(attrs) when is_map(attrs) do
    with {:ok, ch} <- connect(),
         {:ok, resp} <-
           SmidrService.Stub.start_build(ch, %StartBuildRequest{
             config: Map.get(attrs, "config", ""),
             force_clean: Map.get(attrs, "force_clean", false),
             force_image: Map.get(attrs, "force_image", false),
             env_vars: Map.get(attrs, "env_vars", %{}),
             customer: Map.get(attrs, "customer", "")
           }) do
      {:ok, status_to_map(resp)}
    else
      {:error, %GRPC.RPCError{status: 5}} -> {:error, :not_found}
      {:error, reason} -> {:error, grpc_reason(reason)}
    end
  end

  @impl true
  def get_build_status(build_id) when is_binary(build_id) do
    with {:ok, ch} <- connect(),
         {:ok, resp} <-
           SmidrService.Stub.get_build_status(ch, %BuildStatusRequest{build_id: build_id}) do
      {:ok, status_to_map(resp)}
    else
      {:error, %GRPC.RPCError{status: 5}} -> {:error, :not_found}
      {:error, reason} -> {:error, grpc_reason(reason)}
    end
  end

  @impl true
  def list_builds(opts) do
    states =
      opts
      |> Keyword.get(:states, [])
      |> Enum.map(&state_to_enum/1)
      |> Enum.reject(&is_nil/1)

    limit = Keyword.get(opts, :limit, 10)

    with {:ok, ch} <- connect(),
         {:ok, %SmidrApi.Smidr.V1.BuildsList{builds: builds}} <-
           SmidrService.Stub.list_builds(ch, %ListBuildsRequest{states: states, limit: limit}) do
      {:ok, Enum.map(builds, &status_to_map/1)}
    else
      {:error, reason} -> {:error, grpc_reason(reason)}
    end
  end

  @impl true
  def list_artifacts(build_id) when is_binary(build_id) do
    with {:ok, ch} <- connect(),
         {:ok, %SmidrApi.Smidr.V1.ArtifactsList{build_id: _id, artifacts: arts}} <-
           SmidrService.Stub.list_artifacts(ch, %ListArtifactsRequest{build_id: build_id}) do
      {:ok, Enum.map(arts, &artifact_to_map/1)}
    else
      {:error, %GRPC.RPCError{status: 5}} -> {:error, :not_found}
      {:error, reason} -> {:error, grpc_reason(reason)}
    end
  end

  @impl true
  def cancel_build(build_id) when is_binary(build_id) do
    with {:ok, ch} <- connect(),
         {:ok, %SmidrApi.Smidr.V1.CancelResult{} = result} <-
           SmidrService.Stub.cancel_build(ch, %CancelBuildRequest{build_id: build_id}) do
      {:ok, %{success: result.success, message: result.message}}
    else
      {:error, %GRPC.RPCError{status: 5}} -> {:error, :not_found}
      {:error, reason} -> {:error, grpc_reason(reason)}
    end
  end

  @impl true
  def get_logs(build_id, opts) when is_binary(build_id) do
    follow? = Keyword.get(opts, :follow, false)

    if follow? do
      # Follow mode will be implemented via server-sent events or Channels in the HTTP layer.
      # For now, expose as not supported to avoid blocking HTTP requests indefinitely.
      {:error, :follow_not_supported}
    else
      with {:ok, ch} <- connect(),
           {:ok, stream} <-
             SmidrService.Stub.stream_logs(ch, %StreamLogsRequest{
               build_id: build_id,
               follow: false
             }) do
        logs =
          stream
          |> Enum.map(&log_to_map/1)
          |> Enum.reject(&is_nil/1)

        {:ok, logs}
      else
        {:error, %GRPC.RPCError{status: 5}} -> {:error, :not_found}
        {:error, reason} -> {:error, grpc_reason(reason)}
      end
    end
  end

  # --- Private helpers ---

  defp connect do
    # Reuse a single app-wide channel via GRPCChannel manager. The manager
    # prefixes targets with dns:// to ensure the resolver/LB path is used,
    # avoiding the lb_mod=nil refresh bug.
    SmidrApi.GRPCChannel.get_channel()
  end

  # Endpoint is managed by SmidrApi.GRPCChannel; no need to read here

  defp status_to_map(%SmidrApi.Smidr.V1.BuildStatus{} = s) do
    %{
      build_id: s.build_id,
      target: s.target,
      state: enum_to_state(s.state),
      exit_code: s.exit_code,
      error_message: s.error_message,
      started_at: s.started_at,
      completed_at: s.completed_at,
      config_path: s.config_path
    }
  end

  defp artifact_to_map(%SmidrApi.Smidr.V1.Artifact{} = a) do
    %{name: a.name, path: a.path, size: a.size, checksum: a.checksum}
  end

  defp log_to_map({:ok, %SmidrApi.Smidr.V1.LogLine{} = l}), do: log_to_map(l)

  defp log_to_map(%SmidrApi.Smidr.V1.LogLine{} = l) do
    %{timestamp: l.timestamp, stream: l.stream, content: l.content}
  end

  defp log_to_map(_), do: nil

  defp state_to_enum(state) when is_binary(state) do
    up = String.upcase(state)
    # Map UI/API strings like "COMPLETED" to enum atoms like :BUILD_STATE_COMPLETED
    atom = String.to_atom("BUILD_STATE_" <> up)

    case atom do
      a
      when a in [
             :BUILD_STATE_UNKNOWN,
             :BUILD_STATE_QUEUED,
             :BUILD_STATE_PREPARING,
             :BUILD_STATE_BUILDING,
             :BUILD_STATE_EXTRACTING_ARTIFACTS,
             :BUILD_STATE_COMPLETED,
             :BUILD_STATE_FAILED,
             :BUILD_STATE_CANCELLED
           ] ->
        a

      _ ->
        nil
    end
  end

  defp enum_to_state(enum) when is_integer(enum) do
    # Convert integer to atom via value_to_name
    enum
    |> BuildState.key()
    |> to_string()
    |> String.replace_prefix("BUILD_STATE_", "")
  end

  defp enum_to_state(enum) when is_atom(enum) do
    enum
    |> Atom.to_string()
    |> String.replace_prefix("BUILD_STATE_", "")
  end

  defp grpc_reason(%GRPC.RPCError{status: status, message: msg}) do
    Logger.error("gRPC error status=#{status} message=#{msg}")
    :daemon_error
  end

  defp grpc_reason(other) do
    Logger.error("gRPC error: #{inspect(other)}")
    :connection_failed
  end
end

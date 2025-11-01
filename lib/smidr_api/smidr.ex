defmodule SmidrApi.Smidr do
  @moduledoc """
  Orchestration boundary for Smidr operations.
  Delegates to a pluggable client (mock, HTTP, gRPC).
  """
  @type build_id :: String.t()

  # Runtime-configurable client for flexibility across environments
  defp client do
    Application.get_env(:smidr_api, :smidr_client, SmidrApi.Smidr.Client)
  end

  def start_build(attrs) when is_map(attrs), do: client().start_build(attrs)
  def get_build_status(id) when is_binary(id), do: client().get_build_status(id)
  def list_builds(opts \\ []), do: client().list_builds(opts)
  def list_artifacts(id) when is_binary(id), do: client().list_artifacts(id)
  def cancel_build(id) when is_binary(id), do: client().cancel_build(id)
  def get_logs(id, opts \\ []) when is_binary(id), do: client().get_logs(id, opts)
end

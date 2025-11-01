defmodule SmidrApi.Smidr.Client.Hybrid do
  @moduledoc """
  Hybrid client that uses both HTTP and gRPC protocols.

  ## Strategy

  - **HTTP**: Simple request/response operations (start_build, get_build_status, list_builds, etc.)
  - **gRPC**: Streaming operations (get_logs with follow=true)

  ## Configuration

      config :smidr_api, SmidrApi.Smidr.Client.Hybrid,
        http_base_url: "http://localhost:8080",
        grpc_endpoint: "localhost:9090"
  """
  @behaviour SmidrApi.Smidr.Client

  alias SmidrApi.Smidr.Client.HTTP
  alias SmidrApi.Smidr.Client.GRPC

  @impl true
  def start_build(attrs) do
    # Use HTTP for simple request/response
    HTTP.start_build(attrs)
  end

  @impl true
  def get_build_status(build_id) do
    # Use HTTP for simple request/response
    HTTP.get_build_status(build_id)
  end

  @impl true
  def list_builds(opts) do
    # Use HTTP for simple request/response
    HTTP.list_builds(opts)
  end

  @impl true
  def list_artifacts(build_id) do
    # Use HTTP for simple request/response
    HTTP.list_artifacts(build_id)
  end

  @impl true
  def cancel_build(build_id) do
    # Use HTTP for simple request/response
    HTTP.cancel_build(build_id)
  end

  @impl true
  def get_logs(build_id, opts) do
    # Use gRPC for streaming, HTTP for snapshot
    follow? = Keyword.get(opts, :follow, false)

    if follow? do
      GRPC.get_logs(build_id, opts)
    else
      HTTP.get_logs(build_id, opts)
    end
  end
end

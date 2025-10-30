defmodule SmidrApi.Smidr.Client do
  @moduledoc """
  Behaviour for Smidr clients (Mock/HTTP/GRPC).
  Defines the contract for all client implementations.
  """

  @callback start_build(map()) :: {:ok, map()} | {:error, term()}
  @callback get_build_status(String.t()) :: {:ok, map()} | {:error, term()}
  @callback list_builds(keyword()) :: {:ok, list(map())} | {:error, term()}
  @callback list_artifacts(String.t()) :: {:ok, list(map())} | {:error, term()}
  @callback cancel_build(String.t()) :: {:ok, map()} | {:error, term()}
  @callback get_logs(String.t(), keyword()) :: {:ok, list(map())} | {:error, term()}
end

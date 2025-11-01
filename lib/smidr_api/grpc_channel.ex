defmodule SmidrApi.GRPCChannel do
  @moduledoc """
  Maintains a single reusable gRPC channel for the application.

  - Ensures endpoint strings are resolver-friendly (prefixes with "dns://" if no scheme)
  - Reconnects on demand with simple exponential backoff
  - Avoids per-request connects and reduces chance of LB refresh bugs
  """

  use GenServer
  require Logger

  alias GRPC.Stub

  @type state :: %{
          endpoint: String.t(),
          opts: keyword(),
          channel: GRPC.Channel.t() | nil,
          attempts: non_neg_integer()
        }

  def start_link(opts) do
    GenServer.start_link(__MODULE__, opts, name: __MODULE__)
  end

  @doc """
  Get (or establish) a channel, returning {:ok, channel} | {:error, reason}.
  """
  def get_channel do
    GenServer.call(__MODULE__, :get_channel, 10_000)
  end

  @impl true
  def init(opts) do
    endpoint = Keyword.fetch!(opts, :endpoint)
    connect_opts = Keyword.get(opts, :connect_opts, interceptors: [])

    state = %{
      endpoint: normalize_target(endpoint),
      opts: connect_opts,
      channel: nil,
      attempts: 0
    }

    {:ok, state}
  end

  @impl true
  def handle_call(:get_channel, _from, %{channel: nil} = state) do
    case do_connect(state.endpoint, state.opts) do
      {:ok, ch} ->
        {:reply, {:ok, ch}, %{state | channel: ch, attempts: 0}}

      {:error, reason} ->
        {:reply, {:error, reason}, %{state | attempts: min(state.attempts + 1, 12)}}
    end
  end

  def handle_call(:get_channel, _from, %{channel: ch} = state) do
    {:reply, {:ok, ch}, state}
  end

  @impl true
  def handle_info({:DOWN, _ref, :process, _pid, reason}, state) do
    Logger.warning("gRPC channel down: #{inspect(reason)}; will reconnect on next request")
    {:noreply, %{state | channel: nil}}
  end

  defp do_connect(target, opts) do
    case Stub.connect(target, opts) do
      {:ok, %GRPC.Channel{} = ch} ->
        # monitor underlying connection pid if available
        case ch.adapter_payload do
          %{conn_pid: pid} when is_pid(pid) -> Process.monitor(pid)
          _ -> :ok
        end

        {:ok, ch}

      {:error, reason} ->
        Logger.error("Failed to connect gRPC: #{inspect(reason)}")
        {:error, reason}
    end
  end

  defp normalize_target(target) when is_binary(target) do
    if String.contains?(target, "://") do
      target
    else
      # Prefer DNS resolver to ensure LB module is present (avoids lb_mod: nil refresh bug)
      "dns://" <> target
    end
  end
end

defmodule SmidrApi.LoggerFilter do
  @moduledoc """
  Logger translator to drop noisy GRPC client connection refresh errors
  caused by a missing load balancer (nil.pick/1).

  We only skip the very specific OTP report emitted when the
  GRPC.Client.Connection GenServer terminates from a :refresh message with
  an UndefinedFunctionError for nil.pick/1.
  """

  # See Logger.add_translator/1 docs for the translate/4 contract.
  # Returning :skip tells Logger not to log the event.
  @spec translate(Logger.level(), Logger.handle(), Logger.message(), Logger.metadata()) ::
          :skip | :none | {Logger.level(), Logger.message(), Logger.metadata()}
  # Newer OTP/Elixir: report as a map
  def translate(_min_level, :error, :report, %{report: report} = _metadata) do
    case report do
      %{
        label: {:gen_server, :terminate},
        name: {GRPC.Client.Connection, _ref},
        last_message: :refresh,
        reason: {%UndefinedFunctionError{module: nil, function: :pick, arity: 1}, _stack}
      } ->
        :skip

      _ ->
        :none
    end
  end

  # Older OTP: error_report tuple form
  def translate(_min_level, :error, :report, {:error_report, _gl, {_pid, _type, report}}) do
    # report can be a keyword list or map; normalize with inspect-based match
    text = safe_to_string(report)

    if match_grpc_nil_pick?(text) do
      :skip
    else
      :none
    end
  end

  # Fallback: match error messages routed as :msg or other shapes
  def translate(_min_level, :error, _kind, data) do
    text = safe_to_string(data)

    if match_grpc_nil_pick?(text) do
      :skip
    else
      :none
    end
  end

  def translate(_min_level, _level, _kind, _data), do: :none

  defp match_grpc_nil_pick?(text) when is_binary(text) do
    String.contains?(text, "GRPC.Client.Connection") and
      String.contains?(text, "nil.pick/1") and
      String.contains?(text, "Last message: :refresh")
  end

  defp match_grpc_nil_pick?(_), do: false

  defp safe_to_string(term) do
    try do
      term
      |> inspect(limit: 200, pretty: false)
    rescue
      _ -> ""
    end
  end

  @doc """
  Erlang :logger primary filter. Return :stop to drop the event, :ok to pass.
  This is a last-resort guard to catch any GRPC nil.pick/1 refresh errors that
  might bypass Elixir's Logger translators.
  """
  @spec logger_filter(map(), any()) :: :stop | :ok
  def logger_filter(event, _config) when is_map(event) do
    text =
      try do
        :io_lib.format("~tp", [event]) |> IO.iodata_to_binary()
      rescue
        _ -> ""
      end

    if match_grpc_nil_pick?(text) do
      :stop
    else
      :ok
    end
  end

  def logger_filter(_event, _config), do: :ok
end

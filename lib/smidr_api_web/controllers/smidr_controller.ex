defmodule SmidrApiWeb.SmidrController do
  use SmidrApiWeb, :controller
  alias SmidrApi.Smidr

  def start_build(conn, params) do
    case Smidr.start_build(params) do
      {:ok, build} ->
        conn
        |> put_status(:created)
        |> json(build)

      {:error, :missing_config} ->
        conn
        |> put_status(:bad_request)
        |> json(%{error: "config is required"})

      {:error, :missing_target} ->
        conn
        |> put_status(:bad_request)
        |> json(%{error: "target is required"})

      {:error, :missing_customer} ->
        conn
        |> put_status(:bad_request)
        |> json(%{error: "customer is required"})

      # Catch-all for future client implementations (HTTP/gRPC may return other errors)
      {:error, reason} ->
        conn
        |> put_status(:bad_gateway)
        |> json(%{error: to_string(reason)})
    end
  end

  def get_build_status(conn, %{"build_id" => build_id}) do
    case Smidr.get_build_status(build_id) do
      {:ok, status} ->
        json(conn, status)

      {:error, :not_found} ->
        conn
        |> put_status(:not_found)
        |> json(%{error: "Build not found"})

      {:error, reason} ->
        conn
        |> put_status(:bad_gateway)
        |> json(%{error: to_string(reason)})
    end
  end

  def list_builds(conn, params) do
    # Parse states filter (comma-separated string to list)
    states =
      case Map.get(params, "states") do
        nil -> []
        states_str -> String.split(states_str, ",", trim: true)
      end

    # Parse limit with default
    limit =
      case Map.get(params, "limit") do
        nil ->
          10

        limit_str ->
          case Integer.parse(limit_str) do
            {n, _} when n > 0 -> n
            _ -> 10
          end
      end

    case Smidr.list_builds(states: states, limit: limit) do
      {:ok, builds} ->
        json(conn, %{builds: builds})

      {:error, reason} ->
        conn
        |> put_status(:bad_gateway)
        |> json(%{error: to_string(reason)})
    end
  end

  def list_artifacts(conn, %{"build_id" => build_id}) do
    case Smidr.list_artifacts(build_id) do
      {:ok, artifacts} ->
        json(conn, %{build_id: build_id, artifacts: artifacts})

      {:error, :not_found} ->
        conn
        |> put_status(:not_found)
        |> json(%{error: "Build not found"})

      {:error, reason} ->
        conn
        |> put_status(:bad_gateway)
        |> json(%{error: to_string(reason)})
    end
  end

  def cancel_build(conn, %{"build_id" => build_id}) do
    case Smidr.cancel_build(build_id) do
      {:ok, result} ->
        json(conn, result)

      {:error, :not_found} ->
        conn
        |> put_status(:not_found)
        |> json(%{error: "Build not found"})

      {:error, reason} ->
        conn
        |> put_status(:bad_gateway)
        |> json(%{error: to_string(reason)})
    end
  end

  def get_logs(conn, %{"build_id" => build_id} = params) do
    follow = Map.get(params, "follow", "false") == "true"

    case Smidr.get_logs(build_id, follow: follow) do
      {:ok, logs} ->
        json(conn, %{build_id: build_id, logs: logs})

      {:error, :not_found} ->
        conn
        |> put_status(:not_found)
        |> json(%{error: "Build not found"})

      {:error, reason} ->
        conn
        |> put_status(:bad_gateway)
        |> json(%{error: to_string(reason)})
    end
  end
end

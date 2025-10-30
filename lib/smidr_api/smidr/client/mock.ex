defmodule SmidrApi.Smidr.Client.Mock do
  @moduledoc """
  Mock implementation of the Smidr client for development and testing.
  Returns plausible, deterministic data without calling a real daemon.
  """

  @behaviour SmidrApi.Smidr.Client

  @impl true
  def start_build(params) when is_map(params) do
    config = Map.get(params, "config")
    target = Map.get(params, "target")
    customer = Map.get(params, "customer")

    cond do
      is_nil(config) or config == "" ->
        {:error, :missing_config}

      is_nil(target) or target == "" ->
        {:error, :missing_target}

      is_nil(customer) or customer == "" ->
        {:error, :missing_customer}

      true ->
        build_id = generate_build_id()

        {:ok,
         %{
           build_id: build_id,
           target: target,
           state: "QUEUED",
           exit_code: 0,
           error_message: "",
           started_at: System.system_time(:second),
           completed_at: 0,
           config_path: config,
           force_clean: Map.get(params, "forceClean", false),
           force_image: Map.get(params, "forceImage", false),
           env_vars: Map.get(params, "envVars", %{}),
           customer: customer
         }}
    end
  end

  @impl true
  def get_build_status(build_id) when is_binary(build_id) do
    # Simulate different states based on build_id for variety
    state = random_build_state()

    {:ok,
     %{
       build_id: build_id,
       target: "mock-target",
       state: state,
       exit_code: if(state == "FAILED", do: 1, else: 0),
       error_message: if(state == "FAILED", do: "Mock build failed", else: ""),
       started_at: System.system_time(:second) - 3600,
       completed_at:
         if(state in ["COMPLETED", "FAILED", "CANCELLED"],
           do: System.system_time(:second),
           else: 0
         ),
       config_path: "./mock-config.yaml"
     }}
  end

  @impl true
  def list_builds(opts \\ []) do
    limit = Keyword.get(opts, :limit, 10)
    states = Keyword.get(opts, :states, [])

    builds =
      for i <- 1..limit do
        state = Enum.random(["QUEUED", "BUILDING", "COMPLETED", "FAILED"])

        %{
          build_id: "build_mock_#{i}",
          target: "target-#{rem(i, 3) + 1}",
          state: state,
          exit_code: if(state == "FAILED", do: 1, else: 0),
          error_message: "",
          started_at: System.system_time(:second) - i * 600,
          completed_at:
            if(state in ["COMPLETED", "FAILED"],
              do: System.system_time(:second) - i * 300,
              else: 0
            ),
          config_path: "./config-#{i}.yaml"
        }
      end

    # Filter by states if provided
    builds =
      if states != [] do
        Enum.filter(builds, fn build -> build.state in states end)
      else
        builds
      end

    {:ok, builds}
  end

  @impl true
  def list_artifacts(build_id) when is_binary(build_id) do
    artifacts = [
      %{
        name: "core-image.wic",
        path: "/artifacts/#{build_id}/core-image.wic",
        size: 524_288_000,
        checksum: "sha256:#{Base.encode16(:crypto.strong_rand_bytes(32), case: :lower)}"
      },
      %{
        name: "rootfs.tar.gz",
        path: "/artifacts/#{build_id}/rootfs.tar.gz",
        size: 104_857_600,
        checksum: "sha256:#{Base.encode16(:crypto.strong_rand_bytes(32), case: :lower)}"
      },
      %{
        name: "manifest.json",
        path: "/artifacts/#{build_id}/manifest.json",
        size: 2048,
        checksum: "sha256:#{Base.encode16(:crypto.strong_rand_bytes(32), case: :lower)}"
      }
    ]

    {:ok, artifacts}
  end

  @impl true
  def cancel_build(build_id) when is_binary(build_id) do
    {:ok,
     %{
       success: true,
       message: "Build #{build_id} has been cancelled"
     }}
  end

  @impl true
  def get_logs(build_id, opts \\ []) when is_binary(build_id) do
    _follow = Keyword.get(opts, :follow, false)

    logs = [
      %{
        timestamp: System.system_time(:millisecond) - 5000,
        stream: "stdout",
        content: "[INFO] Starting build #{build_id}"
      },
      %{
        timestamp: System.system_time(:millisecond) - 4000,
        stream: "stdout",
        content: "[INFO] Preparing build environment"
      },
      %{
        timestamp: System.system_time(:millisecond) - 3000,
        stream: "stdout",
        content: "[INFO] Running bitbake tasks"
      },
      %{
        timestamp: System.system_time(:millisecond) - 2000,
        stream: "stdout",
        content: "[INFO] Build progress: 45%"
      },
      %{
        timestamp: System.system_time(:millisecond) - 1000,
        stream: "stdout",
        content: "[INFO] Compiling packages"
      }
    ]

    # If follow is true, we'd normally stream, but for Mock we just return snapshot
    {:ok, logs}
  end

  # Generate a unique build ID
  defp generate_build_id do
    "build_" <> Base.encode16(:crypto.strong_rand_bytes(8), case: :lower)
  end

  # Generate a random build state for variety in Mock data
  defp random_build_state do
    Enum.random(["QUEUED", "PREPARING", "BUILDING", "COMPLETED", "FAILED"])
  end
end

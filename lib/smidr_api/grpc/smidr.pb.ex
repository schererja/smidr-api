defmodule SmidrApi.Smidr.V1.BuildState do
  @moduledoc false

  use Protobuf, enum: true, protoc_gen_elixir_version: "0.15.0", syntax: :proto3

  field :BUILD_STATE_UNKNOWN, 0
  field :BUILD_STATE_QUEUED, 1
  field :BUILD_STATE_PREPARING, 2
  field :BUILD_STATE_BUILDING, 3
  field :BUILD_STATE_EXTRACTING_ARTIFACTS, 4
  field :BUILD_STATE_COMPLETED, 5
  field :BUILD_STATE_FAILED, 6
  field :BUILD_STATE_CANCELLED, 7
end

defmodule SmidrApi.Smidr.V1.StartBuildRequest.EnvVarsEntry do
  @moduledoc false

  use Protobuf, map: true, protoc_gen_elixir_version: "0.15.0", syntax: :proto3

  field :key, 1, type: :string
  field :value, 2, type: :string
end

defmodule SmidrApi.Smidr.V1.StartBuildRequest do
  @moduledoc false

  use Protobuf, protoc_gen_elixir_version: "0.15.0", syntax: :proto3

  field :config, 1, type: :string
  field :target, 2, type: :string
  field :force_clean, 3, type: :bool, json_name: "forceClean"
  field :force_image, 4, type: :bool, json_name: "forceImage"

  field :env_vars, 5,
    repeated: true,
    type: SmidrApi.Smidr.V1.StartBuildRequest.EnvVarsEntry,
    json_name: "envVars",
    map: true

  field :customer, 6, type: :string
end

defmodule SmidrApi.Smidr.V1.BuildStatusRequest do
  @moduledoc false

  use Protobuf, protoc_gen_elixir_version: "0.15.0", syntax: :proto3

  field :build_id, 1, type: :string, json_name: "buildId"
end

defmodule SmidrApi.Smidr.V1.BuildStatus do
  @moduledoc false

  use Protobuf, protoc_gen_elixir_version: "0.15.0", syntax: :proto3

  field :build_id, 1, type: :string, json_name: "buildId"
  field :target, 2, type: :string
  field :state, 3, type: SmidrApi.Smidr.V1.BuildState, enum: true
  field :exit_code, 4, type: :int32, json_name: "exitCode"
  field :error_message, 5, type: :string, json_name: "errorMessage"
  field :started_at, 6, type: :int64, json_name: "startedAt"
  field :completed_at, 7, type: :int64, json_name: "completedAt"
  field :config_path, 8, type: :string, json_name: "configPath"
end

defmodule SmidrApi.Smidr.V1.StreamLogsRequest do
  @moduledoc false

  use Protobuf, protoc_gen_elixir_version: "0.15.0", syntax: :proto3

  field :build_id, 1, type: :string, json_name: "buildId"
  field :follow, 2, type: :bool
end

defmodule SmidrApi.Smidr.V1.LogLine do
  @moduledoc false

  use Protobuf, protoc_gen_elixir_version: "0.15.0", syntax: :proto3

  field :timestamp, 1, type: :int64
  field :stream, 2, type: :string
  field :content, 3, type: :string
end

defmodule SmidrApi.Smidr.V1.ListArtifactsRequest do
  @moduledoc false

  use Protobuf, protoc_gen_elixir_version: "0.15.0", syntax: :proto3

  field :build_id, 1, type: :string, json_name: "buildId"
end

defmodule SmidrApi.Smidr.V1.ArtifactsList do
  @moduledoc false

  use Protobuf, protoc_gen_elixir_version: "0.15.0", syntax: :proto3

  field :build_id, 1, type: :string, json_name: "buildId"
  field :artifacts, 2, repeated: true, type: SmidrApi.Smidr.V1.Artifact
end

defmodule SmidrApi.Smidr.V1.Artifact do
  @moduledoc false

  use Protobuf, protoc_gen_elixir_version: "0.15.0", syntax: :proto3

  field :name, 1, type: :string
  field :path, 2, type: :string
  field :size, 3, type: :int64
  field :checksum, 4, type: :string
end

defmodule SmidrApi.Smidr.V1.CancelBuildRequest do
  @moduledoc false

  use Protobuf, protoc_gen_elixir_version: "0.15.0", syntax: :proto3

  field :build_id, 1, type: :string, json_name: "buildId"
end

defmodule SmidrApi.Smidr.V1.CancelResult do
  @moduledoc false

  use Protobuf, protoc_gen_elixir_version: "0.15.0", syntax: :proto3

  field :success, 1, type: :bool
  field :message, 2, type: :string
end

defmodule SmidrApi.Smidr.V1.ListBuildsRequest do
  @moduledoc false

  use Protobuf, protoc_gen_elixir_version: "0.15.0", syntax: :proto3

  field :states, 1, repeated: true, type: SmidrApi.Smidr.V1.BuildState, enum: true
  field :limit, 2, type: :int32
end

defmodule SmidrApi.Smidr.V1.BuildsList do
  @moduledoc false

  use Protobuf, protoc_gen_elixir_version: "0.15.0", syntax: :proto3

  field :builds, 1, repeated: true, type: SmidrApi.Smidr.V1.BuildStatus
end

defmodule SmidrApi.Smidr.V1.Smidr.Service do
  @moduledoc false

  use GRPC.Service, name: "smidr.v1.Smidr", protoc_gen_elixir_version: "0.15.0"

  rpc :StartBuild, SmidrApi.Smidr.V1.StartBuildRequest, SmidrApi.Smidr.V1.BuildStatus

  rpc :GetBuildStatus, SmidrApi.Smidr.V1.BuildStatusRequest, SmidrApi.Smidr.V1.BuildStatus

  rpc :StreamLogs, SmidrApi.Smidr.V1.StreamLogsRequest, stream(SmidrApi.Smidr.V1.LogLine)

  rpc :ListArtifacts, SmidrApi.Smidr.V1.ListArtifactsRequest, SmidrApi.Smidr.V1.ArtifactsList

  rpc :CancelBuild, SmidrApi.Smidr.V1.CancelBuildRequest, SmidrApi.Smidr.V1.CancelResult

  rpc :ListBuilds, SmidrApi.Smidr.V1.ListBuildsRequest, SmidrApi.Smidr.V1.BuildsList
end

defmodule SmidrApi.Smidr.V1.Smidr.Stub do
  @moduledoc false

  use GRPC.Stub, service: SmidrApi.Smidr.V1.Smidr.Service
end

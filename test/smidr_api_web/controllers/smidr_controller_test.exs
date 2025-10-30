defmodule SmidrApiWeb.SmidrControllerTest do
  use SmidrApiWeb.ConnCase

  describe "POST /api/smidr/start" do
    test "creates a build with valid params", %{conn: conn} do
      params = %{
        "config" => "./smidr.yaml",
        "target" => "my-app",
        "customer" => "acme-corp",
        "forceClean" => false,
        "forceImage" => false,
        "envVars" => %{"ENV" => "production"}
      }

      conn = post(conn, ~p"/api/smidr/start", params)

      assert %{
               "build_id" => build_id,
               "target" => "my-app",
               "state" => "QUEUED",
               "config_path" => "./smidr.yaml",
               "customer" => "acme-corp"
             } = json_response(conn, 201)

      assert String.starts_with?(build_id, "build_")
    end

    test "returns 400 when config is missing", %{conn: conn} do
      params = %{
        "target" => "my-app",
        "customer" => "acme-corp"
      }

      conn = post(conn, ~p"/api/smidr/start", params)

      assert %{"error" => "config is required"} = json_response(conn, 400)
    end

    test "returns 400 when target is missing", %{conn: conn} do
      params = %{
        "config" => "./smidr.yaml",
        "customer" => "acme-corp"
      }

      conn = post(conn, ~p"/api/smidr/start", params)

      assert %{"error" => "target is required"} = json_response(conn, 400)
    end

    test "returns 400 when customer is missing", %{conn: conn} do
      params = %{
        "config" => "./smidr.yaml",
        "target" => "my-app"
      }

      conn = post(conn, ~p"/api/smidr/start", params)

      assert %{"error" => "customer is required"} = json_response(conn, 400)
    end
  end

  describe "GET /api/smidr/:build_id/status" do
    test "retrieves build status", %{conn: conn} do
      build_id = "build_test123"
      conn = get(conn, ~p"/api/smidr/#{build_id}/status")

      assert %{
               "build_id" => ^build_id,
               "state" => _state,
               "target" => _target
             } = json_response(conn, 200)
    end
  end

  describe "GET /api/smidr/builds" do
    test "lists all builds with default limit", %{conn: conn} do
      conn = get(conn, ~p"/api/smidr/builds")

      assert %{"builds" => builds} = json_response(conn, 200)
      assert is_list(builds)
      assert length(builds) <= 10
    end

    test "lists builds with custom limit", %{conn: conn} do
      conn = get(conn, ~p"/api/smidr/builds?limit=5")

      assert %{"builds" => builds} = json_response(conn, 200)
      assert length(builds) <= 5
    end

    test "filters builds by state", %{conn: conn} do
      conn = get(conn, ~p"/api/smidr/builds?states=COMPLETED,FAILED")

      assert %{"builds" => builds} = json_response(conn, 200)
      assert is_list(builds)
    end
  end

  describe "GET /api/smidr/:build_id/artifacts" do
    test "lists artifacts for a build", %{conn: conn} do
      build_id = "build_test456"
      conn = get(conn, ~p"/api/smidr/#{build_id}/artifacts")

      assert %{
               "build_id" => ^build_id,
               "artifacts" => artifacts
             } = json_response(conn, 200)

      assert is_list(artifacts)
      assert length(artifacts) > 0

      # Verify artifact structure
      artifact = hd(artifacts)
      assert Map.has_key?(artifact, "name")
      assert Map.has_key?(artifact, "path")
      assert Map.has_key?(artifact, "size")
      assert Map.has_key?(artifact, "checksum")
    end
  end

  describe "POST /api/smidr/:build_id/cancel" do
    test "cancels a build", %{conn: conn} do
      build_id = "build_test789"
      conn = post(conn, ~p"/api/smidr/#{build_id}/cancel")

      assert %{
               "success" => true,
               "message" => message
             } = json_response(conn, 200)

      assert message =~ build_id
    end
  end

  describe "GET /api/smidr/:build_id/logs" do
    test "retrieves logs for a build", %{conn: conn} do
      build_id = "build_test_logs"
      conn = get(conn, ~p"/api/smidr/#{build_id}/logs")

      assert %{
               "build_id" => ^build_id,
               "logs" => logs
             } = json_response(conn, 200)

      assert is_list(logs)
      assert length(logs) > 0

      # Verify log line structure
      log = hd(logs)
      assert Map.has_key?(log, "timestamp")
      assert Map.has_key?(log, "stream")
      assert Map.has_key?(log, "content")
    end

    test "retrieves logs with follow parameter", %{conn: conn} do
      build_id = "build_test_follow"
      conn = get(conn, ~p"/api/smidr/#{build_id}/logs?follow=true")

      assert %{
               "build_id" => ^build_id,
               "logs" => logs
             } = json_response(conn, 200)

      assert is_list(logs)
    end
  end
end

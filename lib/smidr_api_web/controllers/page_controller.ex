defmodule SmidrApiWeb.PageController do
  use SmidrApiWeb, :controller

  def home(conn, _params) do
    render(conn, :home)
  end
end

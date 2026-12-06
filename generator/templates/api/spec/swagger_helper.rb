require "rails_helper"

RSpec.configure do |config|
  config.openapi_root = Rails.root.join("openapi").to_s
  config.openapi_specs = {
    "v1.yml" => {
      openapi: "3.0.1",
      info: { title: "__NAME__ API", version: "v1" },
      paths: {}
    }
  }
  config.openapi_format = :yaml
end

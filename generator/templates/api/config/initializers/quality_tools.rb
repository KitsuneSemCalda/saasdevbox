# Test-time guards. They raise, so a violation fails the example instead of
# printing a warning nobody reads. None of this is loaded outside the test environment.
if Rails.env.test?
  require "committee"

  Rails.application.config.after_initialize do
    Bullet.enable = true
    Bullet.raise = true
    Prosopite.raise = true
    Prosopite.rails_logger = true
  end

  # Every response must match openapi/v1.yml, which the request specs generate.
  # The schema is parsed from the file's contents, not loaded by path: the OpenAPI
  # parser cannot load a path that contains a space.
  schema = Committee::Drivers.load_from_data(
    YAML.safe_load_file(Rails.root.join("openapi/v1.yml")), nil,
    parser_options: { strict_reference_validation: true }
  )
  Rails.application.config.middleware.use Committee::Middleware::ResponseValidation,
    schema: schema,
    parse_response_by_content_type: true,
    raise: true
end

# Blocks migrations that lock tables or lose data on a database in use. The
# gem is only installed in development and test; production never runs migrations here.
if defined?(StrongMigrations)
  StrongMigrations.lock_timeout = 10.seconds
  StrongMigrations.statement_timeout = 1.hour
  StrongMigrations.auto_analyze = true
  StrongMigrations.enabled_checks.each_key { |check| StrongMigrations.enable_check(check) }
end

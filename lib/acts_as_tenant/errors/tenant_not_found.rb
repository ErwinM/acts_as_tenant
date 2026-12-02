module ActsAsTenant
  module Errors
    # Raised when a job runs after its tenant was deleted. Autoloaded because subclassing
    # ActiveJob::DeserializationError loads ActiveJob::Arguments, which must not happen during boot.
    class TenantNotFound < ActiveJob::DeserializationError
    end
  end
end

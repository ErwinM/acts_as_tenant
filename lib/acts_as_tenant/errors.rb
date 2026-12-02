module ActsAsTenant
  class Error < StandardError
  end

  module Errors
    autoload :TenantNotFound, "acts_as_tenant/errors/tenant_not_found"

    class ModelNotScopedByTenant < ActsAsTenant::Error
    end

    class NoTenantSet < ActsAsTenant::Error
    end

    class TenantIsImmutable < ActsAsTenant::Error
    end
  end
end

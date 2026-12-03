module ActsAsTenant
  module ActiveJobExtensions
    def self.prepended(base)
      # Resolve the tenant inside the perform callbacks so `rescue_from`, `retry_on`
      # and `discard_on` can handle a tenant that no longer exists.
      base.before_perform do
        ActsAsTenant.current_tenant = @acts_as_tenant_job_tenant if @acts_as_tenant_global_id
      end

      # Rails 8.1+ defers `perform_all_later` until the transaction commits as well, and it enqueues
      # without calling `enqueue`. Prepend onto Rails' own override so ours runs before it defers;
      # the Railtie only adds that override to `ActiveJob` after this hook has run.
      if ActiveJob.const_defined?(:EnqueueAfterTransactionCommit) && ActiveJob::EnqueueAfterTransactionCommit.const_defined?(:ActiveJobMethods)
        ActiveJob::EnqueueAfterTransactionCommit::ActiveJobMethods.prepend(PerformAllLater)
      end
    end

    module PerformAllLater
      def perform_all_later(*jobs)
        jobs.flatten.each { |job| job.send(:record_tenant) }
        super
      end
    end

    # Record the tenant when the job is enqueued, because Active Job can defer serializing it
    # until the transaction commits (`enqueue_after_transaction_commit`), when another tenant
    # may be current.
    def enqueue(*)
      record_tenant
      super
    end

    def serialize
      # A deserialized job keeps the tenant it was enqueued with, e.g. when it is retried.
      tenant_global_id = defined?(@acts_as_tenant_global_id) ? @acts_as_tenant_global_id : ActsAsTenant.current_tenant&.to_global_id&.to_s
      super.merge("current_tenant" => tenant_global_id)
    end

    def deserialize(job_data)
      @acts_as_tenant_global_id = job_data.delete("current_tenant")
      super
    end

    def perform_now
      return super unless defined?(@acts_as_tenant_global_id)

      # Start without a tenant so a job enqueued without one never inherits the thread's,
      # and restore the thread's tenant once the job is done.
      ActsAsTenant.with_tenant(nil) { super }
    end

    private

    def record_tenant
      @acts_as_tenant_global_id = ActsAsTenant.current_tenant&.to_global_id&.to_s unless defined?(@acts_as_tenant_global_id)
    end

    # Rails loads the arguments before the perform callbacks, so a locator that applies the
    # tenant's scope needs the tenant here already.
    def deserialize_arguments_if_needed
      return super unless @acts_as_tenant_global_id

      @acts_as_tenant_job_tenant = locate_tenant
      ActsAsTenant.with_tenant(@acts_as_tenant_job_tenant) { super }
    end

    # Raise for a deleted tenant as Rails does for a deleted argument. The error's cause is the
    # ActiveRecord::RecordNotFound, so `discard_on ActiveRecord::RecordNotFound` still matches.
    def locate_tenant
      GlobalID::Locator.locate(@acts_as_tenant_global_id)
    rescue ActiveRecord::RecordNotFound
      raise Errors::TenantNotFound
    end
  end
end

class NestedPolymorphicTenantComment < ActiveRecord::Base
  self.table_name = "polymorphic_tenant_comments"
  acts_as_tenant :polymorphic_tenant_commentable, polymorphic: true
  accepts_nested_attributes_for :polymorphic_tenant_commentable
end

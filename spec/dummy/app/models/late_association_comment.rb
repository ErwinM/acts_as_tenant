class LateAssociationComment < ActiveRecord::Base
  self.table_name = "comments"
  acts_as_tenant :account
  belongs_to :commentable, polymorphic: true, autosave: true
end

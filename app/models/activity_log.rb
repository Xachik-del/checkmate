class ActivityLog < ApplicationRecord
  belongs_to :actor, class_name: "User"
  belongs_to :checklist
  belongs_to :assignment, optional: true

  enum :action, %w[
    checklist_created checklist_updated checklist_deleted
    assignment_created assignment_started assignment_completed
  ].index_by(&:itself), validate: true

  scope :newest_first, -> { order(created_at: :desc, id: :desc) }

  # Called explicitly from the operation being logged, inside its transaction.
  def self.record!(action, actor:, checklist:, assignment: nil, metadata: {})
    create!(action: action, actor: actor, checklist: checklist, assignment: assignment, metadata: metadata)
  end

  # Append-only: a saved row cannot be updated or destroyed through Active Record.
  def readonly?
    persisted?
  end
end

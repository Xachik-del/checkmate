class Assignment < ApplicationRecord
  class InvalidTransition < StandardError; end

  belongs_to :checklist
  belongs_to :assignee, class_name: "User"
  belongs_to :assigned_by, class_name: "User"
  has_many :assignment_questions, -> { order(:position, :id) }, dependent: :restrict_with_exception

  enum :status,
    { pending: "pending", in_progress: "in_progress", completed: "completed" },
    default: "pending", validate: true

  scope :open, -> { where.not(status: "completed") }

  validates :note, length: { maximum: 2000 }
  validate :assignee_is_not_the_assigner
  validate :no_other_open_assignment, unless: :completed?

  def overdue?
    due_at.present? && due_at.past? && !completed?
  end

  def start!
    with_lock do
      raise InvalidTransition, "Only a pending assignment can be started" unless pending?

      update!(status: "in_progress", started_at: Time.current)
    end
  end

  def complete!
    raise InvalidTransition, "Only an assignment in progress can be completed" unless in_progress?

    update!(status: "completed", completed_at: Time.current)
  end

  private
    def assignee_is_not_the_assigner
      return unless assignee_id && assignee_id == assigned_by_id

      errors.add(:base, "You cannot assign a checklist to yourself")
    end

    def no_other_open_assignment
      return unless checklist_id && assignee_id

      others = Assignment.open.where(checklist_id: checklist_id, assignee_id: assignee_id).where.not(id: id)
      errors.add(:base, "This user already has an open assignment for this checklist") if others.exists?
    end
end

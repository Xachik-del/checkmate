class Assignment < ApplicationRecord
  class InvalidTransition < StandardError; end

  belongs_to :checklist
  belongs_to :assignee, class_name: "User"
  belongs_to :assigned_by, class_name: "User"
  has_many :assignment_questions, -> { order(:position, :id) }, dependent: :restrict_with_exception
  has_many :answers, through: :assignment_questions

  enum :status,
    { pending: "pending", in_progress: "in_progress", completed: "completed" },
    default: "pending", validate: true

  scope :open, -> { where.not(status: "completed") }

  validates :checklist_title, presence: true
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
      ActivityLog.record!(:assignment_started, actor: assignee, checklist: checklist, assignment: self)
    end
  end

  def complete!
    raise InvalidTransition, "Only an assignment in progress can be completed" unless in_progress?

    update!(status: "completed", completed_at: Time.current)
  end

  # Returns a hash of validation errors, empty if the draft was saved.
  def save_draft(values)
    with_lock do
      raise InvalidTransition, "Answers can only be edited while the assignment is in progress" unless in_progress?

      validator = AnswerValidator.new(assignment_questions, values, final: false)
      next validator.errors unless validator.valid?

      store_answers(validator.values)
      {}
    end
  end

  # Takes already validated values keyed by AssignmentQuestion id; nil removes the answer.
  def store_answers(values)
    assignment_questions.each do |question|
      value = values[question.id]
      answer = question.answer

      if value.nil?
        answer&.destroy!
        question.association(:answer).reset
      elsif answer
        answer.update!(value: value)
      else
        question.create_answer!(value: value)
      end
    end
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

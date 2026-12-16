# A frozen copy of a Question, taken at the moment the checklist was assigned.
class AssignmentQuestion < ApplicationRecord
  belongs_to :assignment
  belongs_to :source_question, class_name: "Question", optional: true
  has_one :answer, dependent: :restrict_with_exception

  enum :question_type, Question.question_types, validate: true

  validates :prompt, :position, presence: true

  def self.snapshot_attributes(question)
    question.slice(:prompt, :question_type, :required, :options, :position)
      .merge(source_question_id: question.id)
  end
end

class Answer < ApplicationRecord
  belongs_to :assignment_question

  validates :value, presence: true
end

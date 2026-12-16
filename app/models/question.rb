class Question < ApplicationRecord
  CHOICE_TYPES = %w[checkbox radio].freeze

  belongs_to :checklist

  enum :question_type,
    { checkbox: "checkbox", radio: "radio", short_text: "short_text", long_text: "long_text" },
    validate: true

  before_validation :clear_options, unless: :choice?
  before_create :assign_position

  validates :prompt, presence: true, length: { maximum: 1000 }
  validate :options_must_be_valid, if: :choice?

  def choice?
    question_type.in?(CHOICE_TYPES)
  end

  # The form edits options as plain text, one option per line.
  def options_text
    Array(options).join("\n")
  end

  def options_text=(text)
    self.options = text.to_s.lines.map(&:strip).reject(&:blank?)
  end

  def move(direction)
    checklist.with_lock do
      siblings = checklist.questions.reload.to_a
      from = siblings.index(self)
      to = direction == "up" ? from - 1 : from + 1
      next false unless to.between?(0, siblings.size - 1)

      siblings[from], siblings[to] = siblings[to], siblings[from]
      siblings.each.with_index(1) { |question, position| question.update_column(:position, position) }
      true
    end
  end

  private
    def clear_options
      self.options = []
    end

    def assign_position
      self.position = checklist.questions.maximum(:position).to_i + 1
    end

    def options_must_be_valid
      unless options.is_a?(Array) && options.all? { |option| option.is_a?(String) && option.present? }
        return errors.add(:options, "must be a list of non-blank strings")
      end

      errors.add(:options, "must contain at least two options") if options.size < 2
      errors.add(:options, "must not contain duplicates") if options.uniq.size != options.size
    end
end

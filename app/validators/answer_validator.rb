# Validates submitted answers against the snapshot questions of one assignment.
#
# `values` is a hash of { assignment_question_id (as string) => raw value } from the form.
# With `final: false` (a draft) required questions may stay empty,
# but everything that is filled in must still have the right type and options.
class AnswerValidator
  MAX_LENGTHS = { "short_text" => 500, "long_text" => 5000 }.freeze

  # Errors keyed by AssignmentQuestion id, plus :base for errors not tied to a question.
  attr_reader :errors

  # Cleaned values keyed by AssignmentQuestion id. nil means "no answer".
  attr_reader :values

  def initialize(questions, values, final:)
    @questions = questions
    @raw_values = values
    @final = final
    @errors = {}
    @values = {}
  end

  def valid?
    errors.clear
    check_question_ids
    @questions.each { |question| validate_question(question) }
    errors.empty?
  end

  private
    def check_question_ids
      unknown_ids = @raw_values.keys.map(&:to_s) - @questions.map { |q| q.id.to_s }
      errors[:base] = "The form contains questions that do not belong to this assignment" if unknown_ids.any?
    end

    def validate_question(question)
      value = normalize(question, @raw_values[question.id.to_s])
      values[question.id] = value

      if value.nil?
        errors[question.id] = "This question is required" if @final && question.required?
      elsif (message = error_for(question, value))
        errors[question.id] = message
      end
    end

    def normalize(question, value)
      case value
      when String
        value = value.gsub("\r\n", "\n")
        value.blank? ? nil : value
      when Array
        # An unchecked checkbox group arrives as [""], thanks to the hidden field in the form.
        items = value.reject { |item| item.is_a?(String) && item.blank? }
        items.empty? && question.checkbox? ? nil : items
      else
        value
      end
    end

    def error_for(question, value)
      case question.question_type
      when "checkbox" then checkbox_error(question, value)
      when "radio" then radio_error(question, value)
      else text_error(question, value)
      end
    end

    def checkbox_error(question, value)
      return "Invalid answer format" unless value.is_a?(Array) && value.all?(String)
      return "Contains an option that is not available" unless (value - question.options).empty?

      "Contains duplicate options" if value.uniq.size != value.size
    end

    def radio_error(question, value)
      return "Invalid answer format" unless value.is_a?(String)

      "Selected option is not available" unless question.options.include?(value)
    end

    def text_error(question, value)
      return "Invalid answer format" unless value.is_a?(String)

      max = MAX_LENGTHS.fetch(question.question_type)
      "Is too long (maximum is #{max} characters)" if value.length > max
    end
end

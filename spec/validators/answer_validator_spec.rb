require "rails_helper"

RSpec.describe AnswerValidator do
  def question(type, required: false, options: [])
    AssignmentQuestion.new(id: 1, question_type: type, required: required, options: options)
  end

  def error_for(question, value, final: true)
    validator = described_class.new([ question ], { "1" => value }, final: final)
    validator.valid?
    validator.errors[1]
  end

  describe "required questions" do
    let(:required) { question("short_text", required: true) }

    [ nil, "", "   ", " \r\n " ].each do |value|
      it "rejects #{value.inspect} on final submission" do
        expect(error_for(required, value)).to eq("This question is required")
      end

      it "accepts #{value.inspect} in a draft" do
        expect(error_for(required, value, final: false)).to be_nil
      end
    end

    it "rejects a checkbox group with nothing checked" do
      q = question("checkbox", required: true, options: %w[A B])
      expect(error_for(q, [ "" ])).to eq("This question is required")
    end
  end

  %w[checkbox radio short_text long_text].each do |type|
    it "lets an optional #{type} stay empty" do
      expect(error_for(question(type, options: %w[A B]), nil)).to be_nil
    end
  end

  describe "radio" do
    let(:radio) { question("radio", options: %w[Yes No]) }

    it "accepts an existing option" do
      expect(error_for(radio, "Yes")).to be_nil
    end

    it "rejects an unknown option" do
      expect(error_for(radio, "Maybe")).to eq("Selected option is not available")
    end

    [ [ "Yes" ], [ "Yes", "No" ], { "a" => "Yes" }, 1 ].each do |value|
      it "rejects #{value.inspect}" do
        expect(error_for(radio, value)).to eq("Invalid answer format")
      end
    end
  end

  describe "checkbox" do
    let(:checkbox) { question("checkbox", options: %w[A B C]) }

    it "accepts several existing options" do
      expect(error_for(checkbox, [ "", "A", "C" ])).to be_nil
    end

    it "rejects an unknown option among valid ones" do
      expect(error_for(checkbox, %w[A Z])).to eq("Contains an option that is not available")
    end

    it "rejects duplicates" do
      expect(error_for(checkbox, %w[A A])).to eq("Contains duplicate options")
    end

    [ "A", { "a" => "A" }, [ [ "A" ] ], [ 1 ] ].each do |value|
      it "rejects #{value.inspect}" do
        expect(error_for(checkbox, value)).to eq("Invalid answer format")
      end
    end

    it "validates options in a draft too" do
      expect(error_for(checkbox, %w[Z], final: false)).to be_present
    end
  end

  { "short_text" => 500, "long_text" => 5000 }.each do |type, max|
    describe type do
      it "accepts #{max} characters" do
        expect(error_for(question(type), "a" * max)).to be_nil
      end

      it "rejects #{max + 1} characters" do
        expect(error_for(question(type), "a" * (max + 1))).to include("too long")
      end

      it "rejects an array" do
        expect(error_for(question(type), [ "text" ])).to eq("Invalid answer format")
      end
    end
  end

  it "rejects ids of questions outside the assignment" do
    validator = described_class.new([ question("short_text") ], { "999" => "x" }, final: false)

    expect(validator).not_to be_valid
    expect(validator.errors[:base]).to include("do not belong")
  end
end

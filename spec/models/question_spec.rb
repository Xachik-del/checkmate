require "rails_helper"

RSpec.describe Question do
  let(:checklist) { create_checklist(create_user) }

  def build_question(type, options = [])
    checklist.questions.new(prompt: "Q", question_type: type, options: options)
  end

  it "rejects an unknown type" do
    question = build_question("date")

    expect(question).not_to be_valid
    expect(question.errors).to be_of_kind(:question_type, :inclusion)
  end

  %w[radio checkbox].each do |type|
    describe type do
      it "is valid with two options" do
        expect(build_question(type, %w[Yes No])).to be_valid
      end

      it "needs at least two options" do
        expect(build_question(type, %w[Yes])).not_to be_valid
      end

      it "rejects blank options" do
        expect(build_question(type, [ "Yes", "  " ])).not_to be_valid
      end

      it "rejects non-string options" do
        expect(build_question(type, [ "Yes", 1 ])).not_to be_valid
      end

      it "rejects duplicate options" do
        expect(build_question(type, %w[Yes Yes])).not_to be_valid
      end
    end
  end

  %w[short_text long_text].each do |type|
    it "stores no options for #{type}" do
      question = build_question(type, %w[Yes No])
      question.save!

      expect(question.reload.options).to eq([])
    end
  end

  describe "ordering" do
    let!(:first) { create_question(checklist, prompt: "first") }
    let!(:second) { create_question(checklist, prompt: "second") }
    let!(:third) { create_question(checklist, prompt: "third") }

    def prompts
      checklist.questions.reload.map(&:prompt)
    end

    it "appends new questions to the end" do
      expect(prompts).to eq(%w[first second third])
    end

    it "moves a question up and down" do
      third.move("up")
      expect(prompts).to eq(%w[first third second])

      first.move("down")
      expect(prompts).to eq(%w[third first second])
    end

    it "does nothing at the edges" do
      first.move("up")
      expect(prompts).to eq(%w[first second third])
    end
  end
end

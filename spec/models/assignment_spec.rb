require "rails_helper"

RSpec.describe Assignment do
  let(:owner) { create_user(name: "Alice") }
  let(:checklist) { create_checklist(owner).tap { |c| create_question(c) } }
  let(:assignment) { assign(checklist, to: create_user(name: "Bob")) }

  describe "lifecycle" do
    it "goes from pending to in_progress to completed" do
      assignment.start!
      expect(assignment).to be_in_progress
      expect(assignment.started_at).to be_present

      assignment.complete!
      expect(assignment).to be_completed
      expect(assignment.completed_at).to be_present
    end

    it "cannot skip in_progress" do
      expect { assignment.complete! }.to raise_error(Assignment::InvalidTransition)
    end

    it "cannot be restarted" do
      assignment.start!
      expect { assignment.start! }.to raise_error(Assignment::InvalidTransition)
    end

    it "cannot be completed twice" do
      assignment.start!
      assignment.complete!
      expect { assignment.complete! }.to raise_error(Assignment::InvalidTransition)
    end
  end

  describe "#overdue?" do
    before { assignment.update!(due_at: 1.hour.ago) }

    it "is true for an open assignment past its due date" do
      expect(assignment).to be_overdue
    end

    it "is false once completed" do
      assignment.start!
      assignment.complete!
      expect(assignment).not_to be_overdue
    end

    it "is false without a due date" do
      assignment.update!(due_at: nil)
      expect(assignment).not_to be_overdue
    end
  end
end

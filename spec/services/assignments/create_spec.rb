require "rails_helper"

RSpec.describe Assignments::Create do
  let(:owner) { create_user(name: "Alice") }
  let(:assignee) { create_user(name: "Bob") }
  let(:checklist) { create_checklist(owner) }
  let!(:color) { create_question(checklist, type: "radio", prompt: "Color?", required: true, options: %w[Red Blue]) }
  let!(:comment) { create_question(checklist, type: "long_text", prompt: "Comment?") }

  it "creates a pending assignment with a copy of every question" do
    assignment = assign(checklist, to: assignee)

    expect(assignment).to be_persisted
    expect(assignment).to be_pending
    expect(assignment.assignment_questions.map(&:source_question_id)).to eq([ color.id, comment.id ])
    expect(assignment.assignment_questions.first).to have_attributes(
      prompt: "Color?", question_type: "radio", required: true, options: %w[Red Blue], position: 1
    )
  end

  it "rolls back the assignment if the snapshot cannot be created" do
    allow(AssignmentQuestion).to receive(:snapshot_attributes).and_return(prompt: nil)

    expect { assign(checklist, to: assignee) }.to raise_error(ActiveRecord::RecordInvalid)
    expect(Assignment.count).to eq(0)
  end

  describe "snapshot independence" do
    let!(:assignment) { assign(checklist, to: assignee) }

    def snapshot
      assignment.assignment_questions.reload.map { |q| [ q.prompt, q.question_type, q.required, q.options, q.position ] }
    end

    let!(:original) { snapshot }

    it "survives editing a source question" do
      color.update!(prompt: "Changed", options: %w[Green Black], required: false)
      expect(snapshot).to eq(original)
    end

    it "survives deleting a source question" do
      color.destroy!
      expect(snapshot).to eq(original)
      expect(assignment.assignment_questions.first.source_question_id).to be_nil
    end

    it "survives adding a question" do
      create_question(checklist, prompt: "New one")
      expect(snapshot).to eq(original)
    end

    it "survives renaming the checklist" do
      checklist.update!(title: "Completely different")
      expect(assignment.reload.checklist_title).to eq("Onboarding")
    end

    it "survives reordering" do
      comment.move("up")
      expect(snapshot).to eq(original)
    end
  end

  describe "open assignment uniqueness" do
    let!(:existing) { assign(checklist, to: assignee) }

    it "rejects a second assignment while the first is pending" do
      duplicate = assign(checklist, to: assignee)

      expect(duplicate).not_to be_persisted
      expect(duplicate.errors[:base]).to include(/already has an open assignment/)
    end

    it "rejects a second assignment while the first is in progress" do
      existing.start!
      expect(assign(checklist, to: assignee)).not_to be_persisted
    end

    it "allows assigning again after completion" do
      existing.start!
      existing.complete!

      expect(assign(checklist, to: assignee)).to be_persisted
    end

    it "is enforced by the database when validations are bypassed" do
      duplicate = existing.dup

      expect { duplicate.save!(validate: false) }.to raise_error(ActiveRecord::RecordNotUnique)
    end

    it "turns a unique index violation into a validation error" do
      allow_any_instance_of(Assignment).to receive(:no_other_open_assignment)
      duplicate = assign(checklist, to: assignee)

      expect(duplicate).not_to be_persisted
      expect(duplicate.errors[:base]).to include(/already has an open assignment/)
    end
  end

  it "rejects assigning to yourself" do
    expect(assign(checklist, to: owner).errors[:base]).to include(/to yourself/)
  end

  it "rejects an unknown user" do
    assignment = described_class.new(checklist: checklist, actor: owner, assignee_id: 0).call

    expect(assignment.errors[:base]).to include("Select a registered user")
  end

  it "rejects a checklist without questions" do
    expect(assign(create_checklist(owner, title: "Empty"), to: assignee)).not_to be_persisted
  end

  it "refuses to act for somebody who does not own the checklist" do
    service = described_class.new(checklist: checklist, actor: assignee, assignee_id: owner.id)

    expect { service.call }.to raise_error(Pundit::NotAuthorizedError)
  end
end

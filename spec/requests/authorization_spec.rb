require "rails_helper"

RSpec.describe "Authorization" do
  let(:owner) { create_user(name: "Alice") }
  let(:assignee) { create_user(name: "Bob") }
  let(:stranger) { create_user(name: "Eve") }
  let(:checklist) { create_checklist(owner).tap { |c| create_question(c, required: true) } }
  let(:question) { checklist.questions.first }
  let!(:assignment) { assign(checklist, to: assignee) }
  let(:answers) { { assignment.assignment_questions.first.id => "Secret answer" } }

  def expect_not_found
    expect(response).to have_http_status(:not_found)
  end

  shared_examples "a user who does not own the checklist" do
    it "cannot view it" do
      get checklist_path(checklist)
      expect_not_found
    end

    it "cannot edit it" do
      get edit_checklist_path(checklist)
      expect_not_found

      patch checklist_path(checklist), params: { checklist: { title: "Hacked" } }
      expect_not_found
      expect(checklist.reload.title).to eq("Onboarding")
    end

    it "cannot delete it" do
      delete checklist_path(checklist)

      expect_not_found
      expect(checklist.reload).not_to be_deleted
    end

    it "cannot assign it" do
      target = create_user(name: "Target")
      expect {
        post checklist_assignments_path(checklist), params: { assignment: { assignee_email: target.email_address } }
      }.not_to change(Assignment, :count)
      expect_not_found
    end

    it "cannot add, change, move or delete its questions" do
      post checklist_questions_path(checklist), params: { question: { prompt: "X", question_type: "short_text" } }
      expect_not_found
      patch checklist_question_path(checklist, question), params: { question: { prompt: "X" } }
      expect_not_found
      patch move_checklist_question_path(checklist, question), params: { direction: "down" }
      expect_not_found
      delete checklist_question_path(checklist, question)
      expect_not_found
      expect(question.reload.prompt).to eq("Question")
    end

    it "cannot open the owner's view of the assignment" do
      get owned_assignment_path(assignment)
      expect_not_found
    end
  end

  describe "as the assignee" do
    before { sign_in assignee }

    it_behaves_like "a user who does not own the checklist"
  end

  describe "as a stranger" do
    before { sign_in stranger }

    it_behaves_like "a user who does not own the checklist"

    it "cannot open someone else's assignment by id" do
      get assignment_path(assignment)
      expect_not_found
    end

    it "cannot start it" do
      post start_assignment_path(assignment)

      expect_not_found
      expect(assignment.reload).to be_pending
    end

    it "cannot save a draft" do
      assignment.start!
      patch save_draft_assignment_path(assignment), params: { answers: answers }

      expect_not_found
      expect(Answer.count).to eq(0)
    end

    it "cannot submit it" do
      assignment.start!
      patch complete_assignment_path(assignment), params: { answers: answers }

      expect_not_found
      expect(assignment.reload).to be_in_progress
    end

    it "cannot view the submitted answers" do
      assignment.start!
      Assignments::Complete.new(assignment: assignment, actor: assignee, answers: answers.stringify_keys).call

      get assignment_path(assignment)
      expect_not_found
      get owned_assignment_path(assignment)
      expect_not_found
    end
  end

  describe "as the owner" do
    before do
      assignment.start!
      sign_in owner
    end

    it "cannot submit on behalf of the assignee" do
      patch complete_assignment_path(assignment), params: { answers: answers }

      expect_not_found
      expect(assignment.reload).to be_in_progress
    end
  end

  it "cannot reach a question of another checklist through one's own checklist" do
    own = create_checklist(stranger)
    sign_in stranger

    delete checklist_question_path(own, question)

    expect_not_found
    expect(Question.exists?(question.id)).to be(true)
  end

  it "Assignments::Complete refuses an actor who is not the assignee" do
    assignment.start!
    service = Assignments::Complete.new(assignment: assignment, actor: owner, answers: {})

    expect { service.call }.to raise_error(Pundit::NotAuthorizedError)
  end
end

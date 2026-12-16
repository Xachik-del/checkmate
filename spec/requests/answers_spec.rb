require "rails_helper"

RSpec.describe "Answering an assignment" do
  let(:owner) { create_user(name: "Alice") }
  let(:assignee) { create_user(name: "Bob") }
  let(:checklist) do
    create_checklist(owner).tap do |c|
      create_question(c, type: "short_text", prompt: "Name?", required: true)
      create_question(c, type: "checkbox", prompt: "Tools?", options: %w[Git Docker])
    end
  end
  let(:assignment) { assign(checklist, to: assignee) }
  let(:name_question) { assignment.assignment_questions.first }
  let(:tools_question) { assignment.assignment_questions.second }

  before do
    assignment.start!
    sign_in assignee
  end

  def draft(answers)
    patch save_draft_assignment_path(assignment), params: { answers: answers }
  end

  def submit(answers)
    patch complete_assignment_path(assignment), params: { answers: answers }
  end

  it "saves an incomplete draft without completing" do
    draft(tools_question.id => [ "", "Git" ])

    expect(response).to redirect_to(assignment_path(assignment))
    expect(assignment.reload).to be_in_progress
    expect(assignment.answers.sole.value).to eq([ "Git" ])
  end

  it "removes an answer that was cleared in a later draft" do
    draft(name_question.id => "Bob")
    draft(name_question.id => "")

    expect(assignment.answers.reload).to be_empty
  end

  it "completes with valid answers" do
    submit(name_question.id => "Bob", tools_question.id => [ "", "Docker" ])

    expect(assignment.reload).to be_completed
    expect(assignment.answers.count).to eq(2)
  end

  it "stores nothing when a required answer is missing" do
    submit(tools_question.id => [ "Git" ])

    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include("This question is required")
    expect(assignment.reload).to be_in_progress
    expect(assignment.answers).to be_empty
  end

  it "rolls back the answers if completing fails" do
    allow_any_instance_of(Assignment).to receive(:complete!).and_raise(ActiveRecord::RecordInvalid)

    expect {
      Assignments::Complete.new(assignment: assignment, actor: assignee, answers: { name_question.id.to_s => "Bob" }).call
    }.to raise_error(ActiveRecord::RecordInvalid)
    expect(assignment.answers.reload).to be_empty
  end

  it "rejects a question id from another assignment" do
    other = assign(checklist, to: create_user(name: "Carol"))
    foreign_id = other.assignment_questions.first.id

    submit(name_question.id => "Bob", foreign_id => "hijack")

    expect(response).to have_http_status(:unprocessable_content)
    expect(assignment.reload).to be_in_progress
    expect(Answer.count).to eq(0)
  end

  it "does not allow changes after completion" do
    submit(name_question.id => "Bob")

    draft(name_question.id => "Changed")
    submit(name_question.id => "Changed again")

    expect(assignment.answers.reload.sole.value).to eq("Bob")
  end

  it "does not allow answering before the assignment is started" do
    pending_assignment = assign(checklist, to: create_user(name: "Carol"))
    delete session_path
    sign_in pending_assignment.assignee

    patch complete_assignment_path(pending_assignment), params: { answers: {} }

    expect(response).to have_http_status(:not_found)
    expect(pending_assignment.reload).to be_pending
  end

  it "hides draft answers from the owner and shows submitted ones" do
    draft(name_question.id => "Secret draft")
    delete session_path
    sign_in owner

    get owned_assignment_path(assignment)
    expect(response.body).not_to include("Secret draft")

    Assignments::Complete.new(assignment: assignment, actor: assignee, answers: { name_question.id.to_s => "Final answer" }).call
    get owned_assignment_path(assignment)
    expect(response.body).to include("Final answer")
  end
end

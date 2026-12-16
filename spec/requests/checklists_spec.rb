require "rails_helper"

RSpec.describe "Checklists" do
  let(:owner) { create_user(name: "Alice") }
  let(:checklist) { create_checklist(owner) }

  before { sign_in owner }

  it "renders the owner's pages" do
    create_question(checklist, type: "radio", options: %w[Yes No])

    [ checklists_path, new_checklist_path, checklist_path(checklist), edit_checklist_path(checklist), new_checklist_question_path(checklist) ].each do |path|
      get path
      expect(response).to have_http_status(:ok), path
    end
  end

  it "creates a question with options entered line by line" do
    post checklist_questions_path(checklist), params: { question: {
      prompt: "Color?", question_type: "radio", options_text: "Red\r\n\r\nBlue\r\n"
    } }

    expect(checklist.questions.sole.options).to eq(%w[Red Blue])
  end

  it "soft deletes a checklist" do
    delete checklist_path(checklist)

    expect(checklist.reload).to be_deleted
    get checklist_path(checklist)
    expect(response).to have_http_status(:not_found)
  end

  it "ignores attempts to change the owner" do
    other = create_user(name: "Bob")
    patch checklist_path(checklist), params: { checklist: { title: "New", user_id: other.id } }

    expect(checklist.reload.user).to eq(owner)
  end
end

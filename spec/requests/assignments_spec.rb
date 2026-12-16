require "rails_helper"

RSpec.describe "Assignments" do
  let(:owner) { create_user(name: "Alice") }
  let(:assignee) { create_user(name: "Bob") }
  let(:checklist) { create_checklist(owner).tap { |c| create_question(c, prompt: "How are you?") } }

  it "lets the owner assign a checklist to a selected user" do
    sign_in owner
    get new_checklist_assignment_path(checklist)
    expect(response).to have_http_status(:ok)

    post checklist_assignments_path(checklist), params: { assignment: { assignee_id: assignee.id, note: "Please" } }

    assignment = Assignment.sole
    expect(response).to redirect_to(owned_assignment_path(assignment))
    [ owned_assignments_path, owned_assignment_path(assignment) ].each do |path|
      get path
      expect(response).to have_http_status(:ok), path
    end
  end

  it "offers other users by name, without the owner and without emails" do
    assignee
    sign_in owner
    get new_checklist_assignment_path(checklist)

    options = Nokogiri::HTML(response.body).css("select#assignment_assignee_id option").map(&:text)
    expect(options).to eq([ "Select a user", "Bob" ])
    expect(response.body).not_to include(assignee.email_address)
  end

  it "shows an error for an unknown user" do
    sign_in owner
    post checklist_assignments_path(checklist), params: { assignment: { assignee_id: 0 } }

    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include("Select a registered user")
  end

  it "ignores status in mass assignment" do
    sign_in owner
    post checklist_assignments_path(checklist), params: { assignment: { assignee_id: assignee.id, status: "completed" } }

    expect(Assignment.sole).to be_pending
  end

  describe "as the assignee" do
    let!(:assignment) { assign(checklist, to: assignee) }

    before { sign_in assignee }

    it "does not change the status on GET" do
      get assignments_path
      get assignment_path(assignment)

      expect(response).to have_http_status(:ok)
      expect(assignment.reload).to be_pending
    end

    it "keeps showing the original title after the checklist is renamed" do
      checklist.update!(title: "Completely different")

      [ assignments_path, assignment_path(assignment) ].each do |path|
        get path
        expect(response.body).to include("Onboarding"), path
        expect(response.body).not_to include("Completely different"), path
      end
    end

    it "starts the assignment with a POST" do
      post start_assignment_path(assignment)

      expect(assignment.reload).to be_in_progress
    end

    it "keeps working after the owner deleted the checklist" do
      checklist.soft_delete!

      get assignment_path(assignment)
      expect(response).to have_http_status(:ok)
      post start_assignment_path(assignment)
      expect(assignment.reload).to be_in_progress
    end
  end
end

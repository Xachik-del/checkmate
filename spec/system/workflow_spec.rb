require "rails_helper"

RSpec.describe "Checklist workflow" do
  before { driven_by :rack_test }

  def register(name)
    visit new_registration_path
    fill_in "Name", with: name
    fill_in "Email", with: "#{name.downcase}@example.com"
    fill_in "Password", with: "password123"
    fill_in "Password confirmation", with: "password123"
    click_button "Create account"
    expect(page).to have_text("Welcome, #{name}!")
    click_button "Sign out"
  end

  def sign_in_as(name)
    visit new_session_path
    fill_in "Email", with: "#{name.downcase}@example.com"
    fill_in "Password", with: "password123"
    click_button "Sign in"
  end

  def add_question(prompt, type, options: nil, required: false)
    click_link "Add question"
    fill_in "Question", with: prompt
    select type, from: "Type"
    fill_in "Options", with: options.join("\n") if options
    check "Required" if required
    click_button "Create Question"
  end

  def card_for(prompt)
    find("li", text: prompt)
  end

  it "goes from registration to reviewing the submitted answers" do
    register "Alice"
    register "Bob"

    sign_in_as "Alice"
    click_link "New checklist"
    fill_in "Title", with: "Release check"
    click_button "Create Checklist"

    add_question "Which browsers?", "Checkbox", options: %w[Chrome Firefox Safari], required: true
    add_question "Ready to ship?", "Radio", options: %w[Yes No], required: true
    add_question "Build number?", "Short text", required: true
    add_question "Any notes?", "Long text"

    click_link "Assign"
    fill_in "Assignee email", with: "bob@example.com"
    click_button "Assign"
    expect(page).to have_text("Checklist assigned.")

    assignment = Assignment.sole
    expect(assignment.assignment_questions.map(&:prompt))
      .to eq([ "Which browsers?", "Ready to ship?", "Build number?", "Any notes?" ])
    click_button "Sign out"

    sign_in_as "Bob"
    click_link "Assigned to me"
    click_link "Release check"
    click_button "Start"
    expect(assignment.reload).to be_in_progress

    within(card_for("Which browsers?")) do
      check "Chrome"
      check "Safari"
    end
    click_button "Save draft"
    expect(page).to have_text("Draft saved.")
    expect(assignment.reload).to be_in_progress

    within(card_for("Ready to ship?")) { choose "Yes" }
    within(card_for("Build number?")) { find("input[type=text]").set("v2.4.1") }
    within(card_for("Any notes?")) { find("textarea").set("All good") }
    click_button "Submit answers"

    expect(page).to have_text("Answers submitted.")
    expect(assignment.reload).to be_completed
    expect(page).to have_no_button("Submit answers")
    click_button "Sign out"

    sign_in_as "Alice"
    click_link "Assigned by me"
    click_link "Release check"
    %w[Chrome Safari Yes v2.4.1].each { |answer| expect(page).to have_text(answer) }
    expect(page).to have_text("All good")
    expect(page).to have_no_text("Firefox")

    expect(ActivityLog.order(:id).pluck(:action)).to eq(%w[
      checklist_created
      checklist_updated checklist_updated checklist_updated checklist_updated
      assignment_created assignment_started assignment_completed
    ])
  end

  it "keeps the assigned form unchanged after the original checklist is edited" do
    alice = create_user(name: "Alice")
    bob = create_user(name: "Bob")
    checklist = create_checklist(alice)
    create_question(checklist, prompt: "Original question")
    assign(checklist, to: bob)

    sign_in_as "Alice"
    visit checklist_path(checklist)
    click_link "Edit", href: edit_checklist_question_path(checklist, checklist.questions.first)
    fill_in "Question", with: "Rewritten question"
    click_button "Update Question"
    add_question "Brand new question", "Short text"
    click_button "Sign out"

    sign_in_as "Bob"
    click_link "Assigned to me"
    click_link "Onboarding"
    expect(page).to have_text("Original question")
    expect(page).to have_no_text("Rewritten question")
    expect(page).to have_no_text("Brand new question")
  end
end

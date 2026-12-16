# Demo data for development. Safe to run more than once.
return unless Rails.env.development?

PASSWORD = "password123"

def seed_user(name)
  User.find_or_create_by!(email_address: "#{name.downcase}@example.com") do |user|
    user.name = name
    user.password = PASSWORD
  end
end

def seed_checklist(owner, title, description, questions)
  owner.checklists.find_or_create_by!(title: title) do |checklist|
    checklist.description = description
  end.tap do |checklist|
    next if checklist.questions.exists?

    Checklist.transaction do
      questions.each { |attributes| checklist.questions.create!(attributes) }
      ActivityLog.record!(:checklist_created, actor: owner, checklist: checklist)
    end
  end
end

def seed_assignment(checklist, assignee, **attributes)
  assignment = Assignments::Create.new(
    checklist: checklist, actor: checklist.user, assignee_email: assignee.email_address, **attributes
  ).call
  raise ActiveRecord::RecordInvalid, assignment unless assignment.persisted?

  assignment
end

alice = seed_user("Alice")
bob = seed_user("Bob")
carol = seed_user("Carol")

onboarding = seed_checklist(alice, "New hire onboarding", "First-week tasks for a new developer.", [
  { prompt: "Which tools have you set up?", question_type: "checkbox", required: true, options: %w[Git Docker Slack IDE] },
  { prompt: "How was the first day?", question_type: "radio", required: true, options: %w[Great Okay Difficult] },
  { prompt: "Your GitHub username", question_type: "short_text", required: true },
  { prompt: "Anything we should improve?", question_type: "long_text" }
])

release = seed_checklist(alice, "Release checklist", "Run through this before shipping to production.", [
  { prompt: "Are all tests green?", question_type: "radio", required: true, options: %w[Yes No] },
  { prompt: "Release version", question_type: "short_text", required: true },
  { prompt: "Rollback plan", question_type: "long_text", required: true }
])

office = seed_checklist(bob, "Office safety walk", "Monthly walkthrough of the office.", [
  { prompt: "Which areas were inspected?", question_type: "checkbox", required: true, options: [ "Kitchen", "Meeting rooms", "Server room" ] },
  { prompt: "Issues found", question_type: "long_text" }
])

if Assignment.none?
  # Pending
  seed_assignment(onboarding, bob, due_at: 5.days.from_now, note: "Welcome aboard! Take your time.")

  # In progress and overdue, with a saved draft
  in_progress = seed_assignment(release, bob, due_at: 2.days.ago, note: "Needed for the December release.")
  in_progress.start!
  in_progress.save_draft(in_progress.assignment_questions.first.id.to_s => "Yes")

  # Completed with answers
  completed = seed_assignment(office, carol)
  completed.start!
  areas, issues = completed.assignment_questions.to_a
  errors = Assignments::Complete.new(assignment: completed, actor: carol, answers: {
    areas.id.to_s => [ "Kitchen", "Server room" ],
    issues.id.to_s => "The fire extinguisher in the kitchen expires next month."
  }).call
  raise "Could not complete the demo assignment: #{errors}" if errors.any?
end

puts "Seeded #{User.count} users, #{Checklist.count} checklists, #{Assignment.count} assignments."
puts "Sign in as alice@example.com, bob@example.com or carol@example.com with password #{PASSWORD}"

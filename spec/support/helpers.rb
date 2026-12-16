module TestHelpers
  PASSWORD = "password123"

  def create_user(name: "Alice", email: "#{name.downcase}@example.com")
    User.create!(name: name, email_address: email, password: PASSWORD)
  end
end

module RequestHelpers
  def sign_in(user)
    post session_path, params: { email_address: user.email_address, password: TestHelpers::PASSWORD }
  end
end

RSpec.configure do |config|
  config.include TestHelpers
  config.include RequestHelpers, type: :request
end

module ChecklistHelpers
  def create_checklist(user, title: "Onboarding")
    user.checklists.create!(title: title)
  end

  def create_question(checklist, type: "short_text", prompt: "Question", required: false, options: [])
    checklist.questions.create!(question_type: type, prompt: prompt, required: required, options: options)
  end
end

RSpec.configure do |config|
  config.include ChecklistHelpers
end

module AssignmentHelpers
  def assign(checklist, to:, **attributes)
    Assignments::Create.new(
      checklist: checklist, actor: checklist.user, assignee_email: to.email_address, **attributes
    ).call
  end
end

RSpec.configure do |config|
  config.include AssignmentHelpers
  config.include ActiveSupport::Testing::TimeHelpers
end

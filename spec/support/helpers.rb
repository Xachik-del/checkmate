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

require "rails_helper"

RSpec.describe User do
  it "requires a name" do
    user = User.new(name: "  ")
    user.validate
    expect(user.errors).to be_of_kind(:name, :blank)
  end

  it "treats emails as unique regardless of case and spaces" do
    create_user(email: "alice@example.com")
    user = User.new(name: "Other", email_address: " ALICE@example.com ", password: "password123")

    expect(user).not_to be_valid
    expect(user.errors).to be_of_kind(:email_address, :taken)
  end

  it "stores a bcrypt digest instead of the password" do
    expect(create_user.password_digest).to start_with("$2a$")
  end
end

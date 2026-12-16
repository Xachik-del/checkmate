require "rails_helper"

RSpec.describe "Authentication" do
  it "registers and signs in a new user" do
    post registration_path, params: { user: {
      name: "Alice", email_address: "alice@example.com",
      password: "password123", password_confirmation: "password123"
    } }

    expect(response).to redirect_to(root_path)
    get root_path
    expect(response).to have_http_status(:ok)
  end

  it "re-renders the form on invalid data" do
    post registration_path, params: { user: { name: "", email_address: "bad", password: "1" } }

    expect(response).to have_http_status(:unprocessable_content)
  end

  it "requires authentication for protected pages" do
    get root_path
    expect(response).to redirect_to(new_session_path)
  end

  it "rejects a wrong password" do
    user = create_user
    post session_path, params: { email_address: user.email_address, password: "wrong" }

    expect(response).to redirect_to(new_session_path)
    get root_path
    expect(response).to redirect_to(new_session_path)
  end

  it "revokes access after sign out" do
    sign_in create_user
    delete session_path

    get root_path
    expect(response).to redirect_to(new_session_path)
  end
end

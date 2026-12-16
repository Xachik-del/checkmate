class ApplicationController < ActionController::Base
  include Authentication
  include Pundit::Authorization

  allow_browser versions: :modern
  stale_when_importmap_changes

  # 404 rather than 403, so the response does not reveal that the record exists.
  rescue_from Pundit::NotAuthorizedError, with: :render_not_found

  private
    def pundit_user
      Current.user
    end

    def render_not_found
      render file: Rails.public_path.join("404.html"), status: :not_found, layout: false
    end
end

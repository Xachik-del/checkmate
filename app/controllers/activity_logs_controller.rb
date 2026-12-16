class ActivityLogsController < ApplicationController
  PER_PAGE = 50

  def index
    authorize ActivityLog
    visible = policy_scope(ActivityLog)

    # Filter choices are built from visible events only, so they reveal nothing extra.
    @actors = User.where(id: visible.select(:actor_id)).order(:name)
    @checklists = Checklist.where(id: visible.select(:checklist_id)).order(:title)

    # Anything that is not a plain id (arrays, hashes, text) means "no filter".
    @user_id = id_param(:user_id)
    @checklist_id = id_param(:checklist_id)

    logs = visible
    logs = logs.where(actor_id: @user_id) if @user_id
    logs = logs.where(checklist_id: @checklist_id) if @checklist_id
    @page = [ params[:page].to_s.to_i, 1 ].max
    @total_pages = [ logs.count.fdiv(PER_PAGE).ceil, 1 ].max
    @page = @total_pages if @page > @total_pages

    @activity_logs = logs.newest_first.includes(:actor, :checklist, :assignment)
      .offset((@page - 1) * PER_PAGE).limit(PER_PAGE)
  end

  private
    def id_param(key)
      value = params[key]
      value.to_i if value.is_a?(String) && value.match?(/\A\d{1,18}\z/)
    end
end

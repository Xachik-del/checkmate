class ActivityLogsController < ApplicationController
  PER_PAGE = 50

  def index
    authorize ActivityLog
    visible = policy_scope(ActivityLog)

    # Filter choices are built from visible events only, so they reveal nothing extra.
    @actors = User.where(id: visible.select(:actor_id)).order(:name)
    @checklists = Checklist.where(id: visible.select(:checklist_id)).order(:title)

    logs = visible
    logs = logs.where(actor_id: params[:user_id]) if params[:user_id].present?
    logs = logs.where(checklist_id: params[:checklist_id]) if params[:checklist_id].present?
    @page = [ params[:page].to_s.to_i, 1 ].max
    @total_pages = [ logs.count.fdiv(PER_PAGE).ceil, 1 ].max
    @page = @total_pages if @page > @total_pages

    @activity_logs = logs.newest_first.includes(:actor, :checklist, :assignment)
      .offset((@page - 1) * PER_PAGE).limit(PER_PAGE)
  end
end

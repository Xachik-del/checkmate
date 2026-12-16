class ActivityLogsController < ApplicationController
  def index
    authorize ActivityLog
    visible = policy_scope(ActivityLog)

    # Filter choices are built from visible events only, so they reveal nothing extra.
    @actors = User.where(id: visible.select(:actor_id)).order(:name)
    @checklists = Checklist.where(id: visible.select(:checklist_id)).order(:title)

    logs = visible
    logs = logs.where(actor_id: params[:user_id]) if params[:user_id].present?
    logs = logs.where(checklist_id: params[:checklist_id]) if params[:checklist_id].present?
    @activity_logs = logs.newest_first.includes(:actor, :checklist).limit(200)
  end
end

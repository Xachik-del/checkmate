# Assignments from the assignee's point of view.
class AssignmentsController < ApplicationController
  before_action :set_assignment, only: %i[show start]

  def index
    authorize Assignment
    @assignments = Current.user.assignments.includes(:checklist, :assigned_by).order(created_at: :desc)
  end

  def show
    authorize @assignment
  end

  def start
    # A double click or a stale tab: the assignment is already started or finished.
    return redirect_to @assignment, alert: "This assignment has already been started." unless @assignment.pending?

    authorize @assignment
    @assignment.start!
    redirect_to @assignment, notice: "Assignment started.", status: :see_other
  rescue Assignment::InvalidTransition
    redirect_to @assignment, alert: "This assignment has already been started."
  end

  private
    def set_assignment
      @assignment = Current.user.assignments.find(params[:id])
    end
end

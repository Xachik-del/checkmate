class ChecklistsController < ApplicationController
  before_action :set_checklist, only: %i[show edit update destroy]

  def index
    authorize Checklist
    @checklists = policy_scope(Checklist).order(created_at: :desc)
  end

  def show
  end

  def new
    @checklist = Current.user.checklists.new
    authorize @checklist
  end

  def create
    @checklist = Current.user.checklists.new(checklist_params)
    authorize @checklist

    if create_checklist
      redirect_to @checklist, notice: "Checklist created. Now add some questions."
    else
      render :new, status: :unprocessable_content
    end
  end

  def edit
  end

  def update
    if update_checklist
      redirect_to @checklist, notice: "Checklist updated."
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    Checklist.transaction do
      @checklist.soft_delete!
      log(:checklist_deleted)
    end

    redirect_to checklists_path, notice: "Checklist deleted.", status: :see_other
  end

  private
    def create_checklist
      Checklist.transaction do
        next false unless @checklist.save

        log(:checklist_created)
        true
      end
    end

    def update_checklist
      Checklist.transaction do
        next false unless @checklist.update(checklist_params)

        log(:checklist_updated) if @checklist.saved_changes?
        true
      end
    end

    def log(action)
      ActivityLog.record!(action, actor: Current.user, checklist: @checklist)
    end

    def set_checklist
      @checklist = Current.user.checklists.kept.find(params[:id])
      authorize @checklist
    end

    def checklist_params
      params.expect(checklist: %i[title description])
    end
end

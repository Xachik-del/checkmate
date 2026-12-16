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

    if @checklist.save
      redirect_to @checklist, notice: "Checklist created. Now add some questions."
    else
      render :new, status: :unprocessable_content
    end
  end

  def edit
  end

  def update
    if @checklist.update(checklist_params)
      redirect_to @checklist, notice: "Checklist updated."
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    @checklist.soft_delete!
    redirect_to checklists_path, notice: "Checklist deleted.", status: :see_other
  end

  private
    def set_checklist
      @checklist = Current.user.checklists.kept.find(params[:id])
      authorize @checklist
    end

    def checklist_params
      params.expect(checklist: %i[title description])
    end
end

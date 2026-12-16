module Assignments
  # Creates an assignment together with the snapshot of the checklist's questions.
  # Returns the assignment: persisted on success, unsaved with errors otherwise.
  class Create
    def initialize(checklist:, actor:, assignee_id:, due_at: nil, note: nil)
      @checklist = checklist
      @actor = actor
      @assignee_id = assignee_id
      @due_at = due_at
      @note = note
    end

    def call
      authorize!

      assignment = build_assignment
      return assignment unless assignable?(assignment)

      Assignment.transaction do
        assignment.save!
        copy_questions_to(assignment)
        log_creation_of(assignment)
      end

      assignment
    rescue ActiveRecord::RecordNotUnique
      # A concurrent request won the race; the partial unique index rejected this one.
      assignment.errors.add(:base, "This user already has an open assignment for this checklist")
      assignment
    end

    private
      attr_reader :checklist, :actor, :assignee_id, :due_at, :note

      def authorize!
        return if ChecklistPolicy.new(actor, checklist).assign?

        raise Pundit::NotAuthorizedError, "not allowed to assign this checklist"
      end

      def build_assignment
        checklist.assignments.new(
          assignee: User.find_by(id: assignee_id),
          assigned_by: actor,
          checklist_title: checklist.title,
          due_at: due_at,
          note: note
        )
      end

      def assignable?(assignment)
        if assignment.assignee.nil?
          assignment.errors.add(:base, "Select a registered user")
        elsif checklist.questions.none?
          assignment.errors.add(:base, "Add at least one question before assigning this checklist")
        else
          assignment.valid?
        end

        assignment.errors.empty?
      end

      def log_creation_of(assignment)
        assignee = assignment.assignee
        ActivityLog.record!(:assignment_created,
          actor: actor, checklist: checklist, assignment: assignment,
          metadata: { assignee_id: assignee.id, assignee_name: assignee.name })
      end

      def copy_questions_to(assignment)
        checklist.questions.each do |question|
          assignment.assignment_questions.create!(AssignmentQuestion.snapshot_attributes(question))
        end
      end
  end
end

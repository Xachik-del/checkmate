module AssignmentsHelper
  STATUS_CLASSES = {
    "pending" => "bg-gray-100 text-gray-700",
    "in_progress" => "bg-amber-100 text-amber-800",
    "completed" => "bg-green-100 text-green-800"
  }.freeze

  def status_badges(assignment)
    badges = [ tag.span(assignment.status.humanize, class: [ "badge", STATUS_CLASSES[assignment.status] ]) ]
    badges << tag.span("Overdue", class: "badge bg-red-100 text-red-800") if assignment.overdue?
    safe_join(badges, " ")
  end

  def due_label(assignment)
    assignment.due_at ? "Due #{l(assignment.due_at, format: :long)} UTC" : "No due date"
  end
end

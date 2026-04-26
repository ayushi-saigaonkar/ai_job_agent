class ApplicationsController < ApplicationController
  COLUMNS = Application::STATUSES.keys.map(&:to_s)  # display order

  def index
    apps = Application.includes(:job).for_kanban
    @apps_by_status = COLUMNS.index_with { |status| apps.select { |a| a.status == status } }
    @counts         = COLUMNS.index_with { |status| @apps_by_status[status].size }
  end
end

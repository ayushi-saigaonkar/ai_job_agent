class Application < ApplicationRecord
  STATUSES = { saved: 0, applied: 1, interview: 2, offer: 3, rejected: 4, withdrawn: 5 }.freeze

  STATUS_LABELS = {
    "saved"     => "Saved",
    "applied"   => "Applied",
    "interview" => "Interview",
    "offer"     => "Offer",
    "rejected"  => "Rejected",
    "withdrawn" => "Withdrawn"
  }.freeze

  belongs_to :job
  belongs_to :candidate_profile

  enum :status, STATUSES, prefix: true

  validates :job_id, uniqueness: true
  validates :status, presence: true

  before_validation :stamp_status_change

  scope :open,        -> { where.not(status: [ :rejected, :withdrawn ]) }
  scope :for_kanban,  -> { order(last_status_change_at: :desc) }

  def status_label
    STATUS_LABELS.fetch(status, status.to_s.titleize)
  end

  private

  def stamp_status_change
    self.last_status_change_at ||= Time.current
    if status_changed?
      self.last_status_change_at = Time.current
      self.applied_at ||= Time.current if status == "applied"
    end
  end
end

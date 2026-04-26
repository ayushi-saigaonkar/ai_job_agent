class Job < ApplicationRecord
  has_one :job_match,   dependent: :destroy
  has_one :application, dependent: :destroy

  validates :external_id, :title, :company, :description, presence: true
  # `source` has a NOT NULL + default "seed" at the DB level — no model-level validation needed.
  validates :external_id, uniqueness: true

  scope :remote_only,    -> { where(remote: true) }
  scope :with_skill,     ->(skill) { where("? = ANY (skills)", skill) }
  scope :search,         ->(q) { q.present? ? where("title ILIKE :q OR company ILIKE :q OR description ILIKE :q", q: "%#{q}%") : all }
  scope :recent,         -> { order(posted_at: :desc) }
  scope :unscored,       -> { left_joins(:job_match).where(job_matches: { id: nil }) }

  def salary_range
    return nil unless salary_min || salary_max
    parts = [ salary_min, salary_max ].compact.map { |v| "#{currency} #{v / 1000}k" }
    parts.uniq.join("–")
  end
end

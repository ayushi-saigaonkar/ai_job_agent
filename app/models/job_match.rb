class JobMatch < ApplicationRecord
  belongs_to :job
  belongs_to :candidate_profile

  validates :job_id, uniqueness: true
  validates :score, numericality: { in: 0..100 }, allow_nil: true

  # Verdict is derived in code from `score` — never asked of Claude.
  def self.verdict_for(score)
    return nil if score.nil?
    case score
    when 80..100 then "strong"
    when 55..79  then "fair"
    else              "weak"
    end
  end
end

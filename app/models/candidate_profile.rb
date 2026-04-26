class CandidateProfile < ApplicationRecord
  has_many :job_matches, dependent: :destroy
  has_many :applications, dependent: :destroy

  validates :full_name, :email, presence: true
  validates :email, uniqueness: { case_sensitive: false }

  def self.instance
    first || raise(ActiveRecord::RecordNotFound, "CandidateProfile not seeded yet — run bin/rails db:seed")
  end
end

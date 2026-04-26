module ApplicationHelper
  # Sonnet 4.6 pricing (April 2026): $3/M input · $15/M output · cache reads ≈ 0.1× input.
  SONNET_INPUT_RATE        = 3.0  / 1_000_000
  SONNET_OUTPUT_RATE       = 15.0 / 1_000_000
  SONNET_CACHE_READ_RATE   = 0.30 / 1_000_000

  def estimated_cost_usd(uncached_input:, cached_input:, output:)
    uncached_input * SONNET_INPUT_RATE +
      cached_input  * SONNET_CACHE_READ_RATE +
      output        * SONNET_OUTPUT_RATE
  end

  def format_usd(amount)
    if amount < 0.01
      "<¢1"
    elsif amount < 1
      "#{(amount * 100).round}¢"
    else
      "$#{format('%.2f', amount)}"
    end
  end
end

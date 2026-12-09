require "test_helper"

# Production keeps its cache in the primary database through Solid Cache, so the
# rate limit counts are shared by every process and survive a deploy (#17).
class ProductionCacheTest < ActiveSupport::TestCase
  test "two Solid Cache stores share one count through the database" do
    store = ActiveSupport::Cache.lookup_store(:solid_cache_store)
    another_process_store = ActiveSupport::Cache.lookup_store(:solid_cache_store)

    assert_equal 1, store.increment("rate-limit:test", 1, expires_in: 1.minute)
    assert_equal 2, another_process_store.increment("rate-limit:test", 1, expires_in: 1.minute)
  end
end

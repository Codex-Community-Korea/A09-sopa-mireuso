local service = game:GetService("StudioTestService")
local result = service:ExecuteMultiplayerTestAsync(2, "CarryIntegration")
assert(result == "PASS", tostring(result))
print("PASS Studio two-client carry integration")

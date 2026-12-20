local result = game:GetService("StudioTestService"):ExecuteMultiplayerTestAsync(2, "TopdownDuo")
assert(result == "PASS", tostring(result))
print("PASS Studio two-client topdown delivery")

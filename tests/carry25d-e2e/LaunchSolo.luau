local result = game:GetService("StudioTestService"):ExecuteMultiplayerTestAsync(1, "TopdownSolo")
assert(result == "PASS", tostring(result))
print("PASS Studio solo topdown delivery")

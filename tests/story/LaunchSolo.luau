local result = game:GetService("StudioTestService"):ExecuteMultiplayerTestAsync(1, "StorySolo")
assert(result == "PASS", tostring(result))
print("PASS Studio solo story")

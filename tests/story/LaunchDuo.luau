local result = game:GetService("StudioTestService"):ExecuteMultiplayerTestAsync(2, "StoryDuo")
assert(result == "PASS", tostring(result))
print("PASS Studio two-client story")

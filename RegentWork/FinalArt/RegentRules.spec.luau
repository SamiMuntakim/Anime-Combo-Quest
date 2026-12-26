local R = require("../RegentRules")
return function(t)
	t.it("one cleanse credit per round from this caster only", function()
		local memory = {}
		assert(R.onCleanse(memory,1,"R","x","CHARM",true)==0)
		assert(R.onCleanse(memory,1,"R","R","CHARM",false)==0)
		assert(R.onCleanse(memory,1,"R","R","BURN",true)==0)
		assert(R.onCleanse(memory,1,"R","R","SILENCE",true)==1)
		assert(R.onCleanse(memory,1,"R","R","CHARM",true)==0)
		assert(R.onCleanse(memory,2,"R","R","CHARM",true)==1)
	end)
	local self = {id="R",bar=0,slot=1,alive=true}
	local a = {id="A",bar=85,slot=2,alive=true}
	local b = {id="B",bar=40,slot=3,alive=true}
	t.it("50 points, closest ally first",function()
		local n,g = R.planTransfer("R",{self,b,a},90,false)
		assert(n==50 and g[1].id=="A" and g[1].amount==15 and g[2].amount==35)
	end)
	t.it("immunity, capacity, dead allies, self fallback and slot ties",function()
		assert(R.planTransfer("R",{self,a},90,true)==0)
		assert(R.planTransfer("R",{self,a},90,false)==15)
		local n,g = R.planTransfer("R",{self,{id="D",bar=20,slot=4,alive=false}},24,false)
		assert(n==24 and g[1].id=="R")
		local _,tie = R.planTransfer("R",{self,{id="C",slot=3,bar=85,alive=true},a},8,false)
		assert(tie[1].id=="A")
	end)
end

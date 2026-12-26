local _, TC = ...
-- Append new IDs in order. Never reorder or reuse a released question ID.
TC.FreshQuizStartDay = 20801 -- December 14, 2026 UTC
TC.FreshQuizBank = {
    {id=1001,question="Which gas do plants absorb during photosynthesis?",answer="Carbon dioxide",choices={"Carbon dioxide","Oxygen","Helium","Hydrogen"},explanation="Carbon dioxide is the correct answer.",source="",difficulty="Normal"},
    {id=1002,question="What is the chemical symbol for gold?",answer="Au",choices={"Au","Ag","Fe","Cu"},explanation="Au is the correct answer.",source="",difficulty="Normal"},
    {id=1003,question="Which planet is closest to the Sun?",answer="Mercury",choices={"Mercury","Mars","Venus","Jupiter"},explanation="Mercury is the correct answer.",source="",difficulty="Normal"},
    {id=1004,question="What is the largest organ of the human body?",answer="Skin",choices={"Skin","Liver","Heart","Lung"},explanation="Skin is the correct answer.",source="",difficulty="Normal"},
    {id=1005,question="How many sides does a hexagon have?",answer="Six",choices={"Six","Five","Seven","Eight"},explanation="Six is the correct answer.",source="",difficulty="Normal"},
    {id=1006,question="Which instrument measures atmospheric pressure?",answer="Barometer",choices={"Barometer","Thermometer","Odometer","Speedometer"},explanation="Barometer is the correct answer.",source="",difficulty="Normal"},
    {id=1007,question="Which country is home to the city of Kyoto?",answer="Japan",choices={"Japan","China","South Korea","Thailand"},explanation="Japan is the correct answer.",source="",difficulty="Normal"},
    {id=1008,question="What is the hardest naturally occurring mineral on the Mohs scale?",answer="Diamond",choices={"Diamond","Quartz","Talc","Calcite"},explanation="Diamond is the correct answer.",source="",difficulty="Normal"},
    {id=1009,question="Which blood cells primarily carry oxygen?",answer="Red blood cells",choices={"Red blood cells","White blood cells","Platelets","Stem cells"},explanation="Red blood cells is the correct answer.",source="",difficulty="Normal"},
    {id=1010,question="In chess, which piece can jump over other pieces?",answer="Knight",choices={"Knight","Bishop","Rook","Queen"},explanation="Knight is the correct answer.",source="",difficulty="Normal"},
    {id=1011,question="What is the chemical formula for water?",answer="H2O",choices={"H2O","CO2","O2","NaCl"},explanation="H2O is the correct answer.",source="",difficulty="Normal"},
    {id=1012,question="Which layer of Earth lies between the crust and core?",answer="Mantle",choices={"Mantle","Atmosphere","Troposphere","Ozone layer"},explanation="Mantle is the correct answer.",source="",difficulty="Normal"},
    {id=1013,question="Who wrote the play Romeo and Juliet?",answer="William Shakespeare",choices={"William Shakespeare","Charles Dickens","Jane Austen","Mark Twain"},explanation="William Shakespeare is the correct answer.",source="",difficulty="Normal"},
    {id=1014,question="Which unit measures electrical resistance?",answer="Ohm",choices={"Ohm","Volt","Ampere","Watt"},explanation="Ohm is the correct answer.",source="",difficulty="Normal"},
    {id=1015,question="How many degrees are in a right angle?",answer="90",choices={"90","45","180","360"},explanation="90 is the correct answer.",source="",difficulty="Normal"},
    {id=1016,question="Which animal group do frogs belong to?",answer="Amphibians",choices={"Amphibians","Reptiles","Mammals","Birds"},explanation="Amphibians is the correct answer.",source="",difficulty="Normal"},
    {id=1017,question="What is the capital of Norway?",answer="Oslo",choices={"Oslo","Stockholm","Helsinki","Copenhagen"},explanation="Oslo is the correct answer.",source="",difficulty="Normal"},
    {id=1018,question="Which part of a plant typically absorbs water from soil?",answer="Roots",choices={"Roots","Petals","Fruit","Seeds"},explanation="Roots is the correct answer.",source="",difficulty="Normal"},
    {id=1019,question="What is the smallest prime number?",answer="2",choices={"2","0","1","3"},explanation="2 is the correct answer.",source="",difficulty="Normal"},
    {id=1020,question="Which metal is liquid at ordinary room temperature?",answer="Mercury",choices={"Mercury","Iron","Aluminium","Copper"},explanation="Mercury is the correct answer.",source="",difficulty="Normal"},
    {id=1021,question="Which force keeps the planets in orbit around the Sun?",answer="Gravity",choices={"Gravity","Friction","Buoyancy","Surface tension"},explanation="Gravity is the correct answer.",source="",difficulty="Normal"},
    {id=1022,question="Which language is the word bonjour from?",answer="French",choices={"French","Italian","Spanish","German"},explanation="French is the correct answer.",source="",difficulty="Normal"},
    {id=1023,question="How many strings does a standard violin have?",answer="Four",choices={"Four","Three","Five","Six"},explanation="Four is the correct answer.",source="",difficulty="Normal"},
    {id=1024,question="Which process turns a liquid into a gas at its surface?",answer="Evaporation",choices={"Evaporation","Condensation","Freezing","Melting"},explanation="Evaporation is the correct answer.",source="",difficulty="Normal"},
    {id=1025,question="What is the sum of the interior angles of a triangle on a flat plane?",answer="180 degrees",choices={"180 degrees","90 degrees","270 degrees","360 degrees"},explanation="180 degrees is the correct answer.",source="",difficulty="Normal"},
    {id=1026,question="Which continent contains the Sahara Desert?",answer="Africa",choices={"Africa","Asia","Australia","South America"},explanation="Africa is the correct answer.",source="",difficulty="Normal"},
    {id=1027,question="What does a light-year measure?",answer="Distance",choices={"Distance","Time","Brightness","Temperature"},explanation="Distance is the correct answer.",source="",difficulty="Normal"},
    {id=1028,question="Which part of the eye controls how much light enters?",answer="Iris",choices={"Iris","Retina","Optic nerve","Cornea"},explanation="Iris is the correct answer.",source="",difficulty="Normal"},
    {id=1029,question="What is the main gas in Earth's atmosphere?",answer="Nitrogen",choices={"Nitrogen","Oxygen","Carbon dioxide","Hydrogen"},explanation="Nitrogen is the correct answer.",source="",difficulty="Normal"},
    {id=1030,question="What is the Roman numeral for fifty?",answer="L",choices={"L","C","D","X"},explanation="L is the correct answer.",source="",difficulty="Normal"},
    {id=1031,question="Which country gave the Statue of Liberty to the United States?",answer="France",choices={"France","Spain","Italy","Greece"},explanation="France is the correct answer.",source="",difficulty="Normal"},
    {id=1032,question="Which type of rock forms when magma or lava cools?",answer="Igneous",choices={"Igneous","Sedimentary","Metamorphic","All rock types"},explanation="Igneous is the correct answer.",source="",difficulty="Normal"},
    {id=1033,question="Which musical symbol raises a note by a semitone?",answer="Sharp",choices={"Sharp","Flat","Natural","Rest"},explanation="Sharp is the correct answer.",source="",difficulty="Normal"},
    {id=1034,question="Which part of a cell contains most of its DNA in humans?",answer="Nucleus",choices={"Nucleus","Cell membrane","Ribosome","Cytoplasm"},explanation="Nucleus is the correct answer.",source="",difficulty="Normal"},
    {id=1035,question="How many faces does a cube have?",answer="Six",choices={"Six","Four","Eight","Twelve"},explanation="Six is the correct answer.",source="",difficulty="Normal"},
    {id=1036,question="Which famous detective lives at 221B Baker Street?",answer="Sherlock Holmes",choices={"Sherlock Holmes","Hercule Poirot","Miss Marple","Philip Marlowe"},explanation="Sherlock Holmes is the correct answer.",source="",difficulty="Normal"},
    {id=1037,question="Which ocean lies between Africa and Australia?",answer="Indian Ocean",choices={"Indian Ocean","Atlantic Ocean","Arctic Ocean","Southern Ocean"},explanation="Indian Ocean is the correct answer.",source="",difficulty="Normal"},
    {id=1038,question="What is the freezing point of pure water at standard atmospheric pressure in Celsius?",answer="0 degrees",choices={"0 degrees","10 degrees","32 degrees","100 degrees"},explanation="0 degrees is the correct answer.",source="",difficulty="Normal"},
    {id=1039,question="Which animal is a mammal?",answer="Dolphin",choices={"Dolphin","Shark","Crocodile","Penguin"},explanation="Dolphin is the correct answer.",source="",difficulty="Normal"},
    {id=1040,question="Which punctuation mark commonly joins two words in a compound such as well-known?",answer="Hyphen",choices={"Hyphen","Colon","Apostrophe","Semicolon"},explanation="Hyphen is the correct answer.",source="",difficulty="Normal"},
}

local function QuestionKey(question)
    return question:lower():gsub("[%p%s]+","")
end

function TC.FreshDailyQuiz(day, state)
    if day<TC.FreshQuizStartDay then return end
    local f=TC.db.fun
    if not f.quizQuestionHistory then
        local history={retiredLegacy=true,seen={}}
        for oldDay,old in pairs(f.days) do
            for _,answer in pairs(old.answers or {}) do
                if answer.id then history.seen[answer.id]=tonumber(oldDay) or 0 end
            end
        end
        f.quizQuestionHistory=history
    end
    local history=f.quizQuestionHistory
    history.seen=history.seen or {}
    history.prompts=history.prompts or {}
    local byID,blocked={},{}
    -- Retire prompt text too, so copying an old question to a new ID cannot
    -- accidentally bring it back. Historical answers remain untouched.
    for _,pool in ipairs({TC.QuizBank,TC.QuizOtherGames,TC.QuizGeneral,TC.QuizYearOnlyOverrides}) do
        for _,q in pairs(pool) do blocked[QuestionKey(q.question)]=true end
    end
    for _,q in ipairs(TC.FreshQuizBank) do
        local key=QuestionKey(q.question)
        if not byID[q.id] and not blocked[key] then byID[q.id]=q; blocked[key]=true end
    end
    if not state.quizQuestionIDs or (#state.quizQuestionIDs==0 and not next(state.answers)) then
        local ids={}
        -- Calendar slots keep guildmates in agreement even if they skip days.
        -- There is deliberately no modulo or fallback to the retired bank.
        local batch={startDay=TC.FreshQuizStartDay,first=1,count=40}
        for _,scheduled in ipairs(TC.FreshQuizBatches or {}) do
            if scheduled.startDay<=day and scheduled.startDay>=batch.startDay then batch=scheduled end
        end
        local first=batch.first+(day-batch.startDay)*5
        local last=math.min(first+4,batch.first+batch.count-1)
        for i=first,last do
            local q=TC.FreshQuizBank[i]
            if not q or byID[q.id]~=q or (history.seen[q.id] and history.seen[q.id]~=day) or
                (history.prompts[QuestionKey(q.question)] and history.prompts[QuestionKey(q.question)]~=day) then break end
            ids[#ids+1]=q.id
        end
        -- Share only complete five-question rounds with existing clients.
        if #ids~=5 then ids={} end
        state.quizQuestionIDs=ids
        for _,id in ipairs(ids) do
            history.seen[id]=day
            history.prompts[QuestionKey(byID[id].question)]=day
        end
    end
    local result={}
    for _,id in ipairs(state.quizQuestionIDs) do
        if not byID[id] then return {} end
        result[#result+1]=byID[id]
    end
    return result
end

local _,TC=...
function TC.FoldPlayerName(name)
    -- byte-wise string.lower is locale-dependent on Windows and can turn
    -- UTF-8 lead bytes into different bytes. Only lowercase ASCII byte ranges.
    name=name:gsub("[A-Z]",function(letter) return letter:lower() end)
    for upper,lower in pairs({["À"]="à",["Á"]="á",["Â"]="â",["Ã"]="ã",["Ä"]="ä",["Å"]="å",["Æ"]="æ",["Ç"]="ç",["È"]="è",["É"]="é",["Ê"]="ê",["Ë"]="ë",["Ì"]="ì",["Í"]="í",["Î"]="î",["Ï"]="ï",["Ð"]="ð",["Ñ"]="ñ",["Ò"]="ò",["Ó"]="ó",["Ô"]="ô",["Õ"]="õ",["Ö"]="ö",["Ø"]="ø",["Ù"]="ù",["Ú"]="ú",["Û"]="û",["Ü"]="ü",["Ý"]="ý",["Þ"]="þ",["ẞ"]="ß"}) do name=name:gsub(upper,lower) end
    return name
end
function TC.IsGuildMaster(owner)
    if not TC.guildKey then return false end
    if owner==TC.owner then local _,_,rank=GetGuildInfo("player"); return rank~=nil and rank==0 end
    local member=TC.GuildRoster()[owner]
    if member then return member.rank==0 end
    return nil
end
function TC.WordReward(guesses) return ({5,3,2,1,1,1})[guesses] or 0 end
function TC.WordBoards()
    local d,day=TC.DailyState()
    local colors={}
    for _,word in ipairs(d.guesses) do
        for _,value in ipairs(TC.WordFeedback(word,TC.WordAnswer())) do colors[#colors+1]=tostring(value) end
    end
    local rows={{own=true,name=TC.db.fun.display,board={day=day,result=d.wordleResult or 0,colors=table.concat(colors),guesses=table.concat(d.guesses,",")}}}
    for account,p in pairs(TC.store.social.accounts) do
        local board=p.wordBoard
        if account~=TC.db.fun.account and board and board.day==TC.DayID() then rows[#rows+1]={name=p.name,board=board} end
    end
    table.sort(rows,function(a,b) if not not a.own~=not not b.own then return not not a.own end; return a.name<b.name end); return rows
end
function TC.BroadcastWordBoard()
    local d,day=TC.DailyState()
    if not d.wordleResult then return end
    local colors={}
    for _,word in ipairs(d.guesses) do
        for _,value in ipairs(TC.WordFeedback(word,TC.WordAnswer())) do colors[#colors+1]=tostring(value) end
    end
    if d.wordleResult<=6 then
        TC.QueueGuildPacket("wordle-board",table.concat({"FW",TC.db.fun.account,day,d.wordleResult,table.concat(colors)},"\t"))
    end
    TC.QueueGuildPacket("wordle-guesses",table.concat({"FW2",TC.db.fun.account,day,d.wordleResult,table.concat(colors),table.concat(d.guesses,",")},"\t"))
end

function TC.ShowWordGuessTooltip(frame,entry)
    if not GameTooltip or not entry then return end
    GameTooltip:SetOwner(frame,"ANCHOR_LEFT")
    GameTooltip:AddLine(TC.Clean(entry.own and "You" or entry.name,32),1,0.82,0)
    local d,day=TC.DailyState()
    if entry.board.day~=day then
        GameTooltip:AddLine("Results are from another day.",1,1,1)
    elseif not d.wordleResult then
        GameTooltip:AddLine("Finish your Wordle to reveal guesses.",1,1,1)
    elseif not entry.board.guesses then
        GameTooltip:AddLine("Guesses unavailable. This player needs to update and sync.",1,1,1,true)
    else
        local row=0
        local colors={["0"]="909090",["1"]="dfc451",["2"]="70c482"}
        for word in entry.board.guesses:gmatch("[a-z]+") do
            row=row+1
            local letters={}
            for i=1,5 do
                local color=colors[entry.board.colors:sub((row-1)*5+i,(row-1)*5+i)] or "ffffff"
                letters[i]="|cff"..color..word:sub(i,i):upper().."|r"
            end
            GameTooltip:AddLine(row..".  "..table.concat(letters," "),1,1,1)
        end
    end
    GameTooltip:Show()
end

local _,TC=...
local function Place(widget,x,y,width,height)
    widget:ClearAllPoints(); widget:SetPoint("TOPLEFT",x,-y)
    if width then widget:SetWidth(width) end; if height then widget:SetHeight(height) end
end
function TC.PositionWordInput(p)
    local active=math.min(#TC.DailyState().guesses,5)
    Place(p.entry,p.gridX,p.gridY+active*44,216,40)
end
function TC.LayoutSocialPages(window,main,pages)
    if not pages then return end
    local width,height=window:GetWidth(),window:GetHeight()
    Place(window.balance,12,4,width-24,18); window.balance:SetJustifyH("CENTER")
    local count=#window.tabs
    local tabWidth=math.min(116,math.floor((width-40-(count-1)*8)/count))
    local tabX=(width-(tabWidth*count+(count-1)*8))/2
    for i,b in ipairs(window.tabs) do Place(b,tabX+(i-1)*(tabWidth+8),30,tabWidth,26) end
    local content=width-48; local left=(width-content)/2
    TC.LayoutAim(pages.aim,width,height)
    local q=pages.quiz; local top=68+math.max(0,math.floor((height-68-374)/2))
    local quizWidth=content-228; local center=left+quizWidth/2
    Place(q.header,left,top,quizWidth,18); q.header:SetJustifyH("CENTER")
    Place(q.question,left,top+26,quizWidth,52); q.question:SetJustifyH("CENTER")
    local answerWidth=math.min(360,quizWidth-24)
    for i,b in ipairs(q.buttons) do Place(b,center-answerWidth/2,top+94+(i-1)*48,answerWidth,40) end
    Place(q.message,left,top+286,quizWidth,52); q.message:SetJustifyH("CENTER")
    Place(q.previous,center-128,top+346,120,28); Place(q.next,center+8,top+346,120,28)
    q.resultsHeight=height-84
    Place(q.guildArea,left+quizWidth+24,80,196,height-96)
    TC.LayoutQuizResults(q,#TC.QuizBoards())
    local w=pages.wordle; top=68+math.max(0,math.floor((height-68-400)/2))
    Place(w.header,12,top,width-24,18); Place(w.message,12,top+18,width-24,18)
    w.gridX=(width-216)/2; w.gridY=top+36
    -- Guild boards end before the keyboard, irrespective of window height.
    w.boardVisible=4; w.EnsureRows(w.boardVisible)
    Place(w.miniArea,width-196,w.gridY+12,172,236)
    TC.LayoutWordResults(w,#TC.WordBoards())
    for row=1,6 do for col=1,5 do Place(w.cells[row][col],w.gridX+(col-1)*44,w.gridY+(row-1)*44,40,40) end end
    for row,letters in ipairs({"QWERTYUIOP","ASDFGHJKL","ZXCVBNM"}) do
        local keys={}; if row==3 then keys[#keys+1]="ENTER" end
        for key in letters:gmatch(".") do keys[#keys+1]=key end
        if row==3 then keys[#keys+1]="DEL" end
        local total=0; for _,key in ipairs(keys) do total=total+(#key>1 and 62 or 40)+4 end
        local x=(width-total+4)/2
        for _,key in ipairs(keys) do local size=#key>1 and 62 or 40
            Place(w.keys[key],x,w.gridY+272+(row-1)*32,size,28); x=x+size+4
        end
    end
    TC.PositionWordInput(w)
    local c=pages.credits
    local parchment=not TC.IsModernUI()
    local creditLeft=left+(parchment and 2 or 0)
    local creditRowWidth=content-(parchment and 4 or 20)
    local creditNameWidth=math.floor(creditRowWidth*0.40)
    local creditNumberWidth=(creditRowWidth-creditNameWidth-16)/3
    local creditKeys={"player","quiz","wordle","credits"}
    for i,header in ipairs(c.headers) do
        local x=i==1 and 8 or creditNameWidth+8+(i-2)*creditNumberWidth
        Place(header,creditLeft+x,82,i==1 and creditNameWidth-12 or creditNumberWidth-12,22)
        local capX=i==1 and 0 or creditNameWidth+(i-2)*creditNumberWidth
        TC.LayoutPageColumnHeader(c,header,creditLeft+capX,76,(i==1 and creditNameWidth or creditNumberWidth)-2,26,i==1 and "LEFT" or "RIGHT")
    end
    c.visible=math.max(1,math.floor((height-132)/32))
    c.EnsureRows(c.visible)
    for i,b in ipairs(c.rows) do
        Place(b,creditLeft,110+(i-1)*32,creditRowWidth,28)
        for column,key in ipairs(creditKeys) do
            local x=column==1 and 8 or creditNameWidth+8+(column-2)*creditNumberWidth
            Place(b.columns[key],x,4,column==1 and creditNameWidth-12 or creditNumberWidth-12,20)
        end
    end
    local shown=math.min(c.visible,#TC.ScoreRows(c.mode,c.ascending))
    Place(c.scrollBar,left+content+(parchment and 8 or -12),110,12,math.max(24,shown*32-4))
    TC.LayoutPageListBorder(c,"scores",left-(parchment and 4 or 6),parchment and 98 or 76,content+(parchment and 8 or 12),shown*32+(parchment and 18 or 40))
    local v=pages.pvp
    local rowWidth=content-20
    local nameWidth=math.floor(rowWidth*0.30)
    local numberWidth=(rowWidth-nameWidth-16)/5
    local keys={"player","kills","deaths","hero","shame","best"}
    for i,header in ipairs(v.headers) do
        local x=i==1 and 8 or nameWidth+8+(i-2)*numberWidth
        local headerWidth=i==1 and nameWidth-12 or numberWidth-12
        if header.mode=="kills" then
            local expanded=math.max(headerWidth,160)
            x=x-(expanded-headerWidth); headerWidth=expanded
        end
        Place(header,left+x,82,headerWidth,22)
        local capX=i==1 and 0 or nameWidth+(i-2)*numberWidth
        TC.LayoutPageColumnHeader(v,header,left+capX,82,(i==1 and nameWidth or numberWidth)-2,30,i==1 and "LEFT" or "RIGHT")
    end
    local pvpRowTop=parchment and 120 or 110
    v.visible=math.max(1,math.floor((height-(parchment and 246 or 236))/32))
    v.EnsureRows(v.visible)
    for i,b in ipairs(v.rows) do
        Place(b,left,pvpRowTop+(i-1)*32,rowWidth,28)
        for column,key in ipairs(keys) do
            local x=column==1 and 8 or nameWidth+8+(column-2)*numberWidth
            Place(b.columns[key],x,4,column==1 and nameWidth-12 or numberWidth-12,20)
        end
    end
    Place(v.scrollBar,left+content-12,pvpRowTop,12,v.visible*32-4)
    TC.LayoutPageListBorder(v,"pvp",left-6,parchment and 108 or 76,content+12,v.visible*32+(parchment and 20 or 40))
    Place(v.detail,left,height-112,content,68); Place(v.tracking,left,height-40,content,32)
end

function TC.LayoutQuizResults(page,count)
    page.boardVisible=math.max(1,math.floor(((page.resultsHeight or 380)-96)/48))
    page.EnsureRows(page.boardVisible)
    local shown=math.min(count,page.boardVisible)
    Place(page.guildHint,0,68+shown*48,196,20)
    local border=TC.LayoutPageListBorder(page.guildArea,"daily",-12,40,220,shown*48+16)
    border:SetShown(shown>0)
end
function TC.LayoutWordResults(page,count)
    local rows=math.ceil(math.min(count,page.boardVisible or 4)/2)
    local border=TC.LayoutPageListBorder(page.miniArea,"solves",-12,20,196,24+rows*80)
    border:SetShown(count>0)
end

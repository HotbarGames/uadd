-- The stand-in's mixin methods (after UI.lua): DialogueUI's global mixins by the names it gives them, the quest
-- type frame and the footer's complete button. Option buttons and the complete button set their label through
-- DUIDialogOptionButtonMixin:SetButtonText, the quest type tag through DUIDialogQuestTypeFrameMixin:SetRightText:
-- the methods UALL Forever's DialogueUIHooks.lua wraps (flow_dialogueui_uallf.py). Here they only set the text
-- (DialogueUI also lays the button out). The type frame and the button only with DUI_STANDIN_FOOTER set before
-- the game starts (flow_dialogueui_uallf.py): two more frames would move the other flows' frame-visit budgets.
local S = DialogueUIStandIn
local quest = DUIQuestFrame

DUIDialogOptionButtonMixin = {}
function DUIDialogOptionButtonMixin:SetButtonText(name) self.Name:SetText(name) end
DUIDialogQuestTypeFrameMixin = {}
function DUIDialogQuestTypeFrameMixin:SetRightText(text) self.Text:SetText(text) end
if not rawget(_G, "DUI_STANDIN_FOOTER") then return end

-- The quest type tag goes through its type frame, kept in a pool as DialogueUI does.
quest.TypeFrame = Mixin(CreateFrame("Frame", nil, quest), DUIDialogQuestTypeFrameMixin)
quest.TypeFrame:SetPoint("TOPLEFT", quest, "TOPLEFT", 0, 0)
quest.TypeFrame.Text = S.texts.difficulty
S.setters.difficulty = function(text) quest.TypeFrame:SetRightText(text) end
quest.questTypeFramePool = { ProcessAllObjects = function(_, fn) fn(quest.TypeFrame) end }

-- The footer's complete button, made at load (DialogueUI makes AcceptButton and ExitButton on first need): its
-- type "complete", its label L["Complete Quest"] (the game's COMPLETE: "Complete", a verb).
local b = Mixin(CreateFrame("Button", nil, quest), DUIDialogOptionButtonMixin)
quest.AcceptButton = b
b:SetPoint("TOPLEFT", quest, "TOPLEFT", 0, 0)
b.owner, b.type = quest, "complete"
b.Name = S.Text(b, "DUIFont_Quest_Quest", "complete", function(l) return l["Complete Quest"] end)
b:SetFontString(b.Name)
S.setters.complete = function(text) b:SetButtonText(text) end
S.QUEST_TEXTS[#S.QUEST_TEXTS + 1] = { "complete" }

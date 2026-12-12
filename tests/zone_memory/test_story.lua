local H = require("harness")
local T = {}

local function has_set(list)
	local s = {}
	for _, k in ipairs(list or {}) do s[k] = true end
	return function(info) return s[info] == true end
end

local function line(key)
	for _, l in ipairs(bzm_story.LINES) do
		if l.key == key then return l end
	end
end

function T.three_storylines_with_their_step_counts()
	H.eq(#bzm_story.LINES, 3)
	H.eq(bzm_story.LINES[1].key, "ll")
	H.eq(bzm_story.LINES[2].key, "ms")
	H.eq(bzm_story.LINES[3].key, "oa")
	H.eq(#line("ll").steps, 20)
	H.eq(#line("ms").steps, 20)
	H.eq(#line("oa").steps, 10)
end

function T.nothing_done_names_the_first_step()
	local p = bzm_story.progress(has_set({}))
	H.eq(p.ll.done, 0)
	H.eq(p.ll.total, 20)
	H.eq(p.ll.current, "lttz_ll_find_doctor_task_title")
	H.eq(p.ll.finished, false)
	H.eq(p.oa.current, "lttz_oa_encrypted_transmission_name")
end

function T.alternatives_and_faction_variants_count_once()
	local p = bzm_story.progress(has_set({ "living_legend_doctor", "lttz_ll_visit_agro_ug_task_done", "living_legend_aslan" }))
	H.eq(p.ll.done, 3, "Blackjack instead of Barkeep still counts")
	H.eq(p.ll.current, "lttz_ll_call_north_task_title")
	local m = bzm_story.progress(has_set({ "mortal_sin_red_forest" }))
	H.eq(m.ms.done, 1)
end

function T.every_branch_of_a_storyline_can_finish_it()
	-- Mortal Sin: Voronin sends you to defend one psy installation, not both
	local m = bzm_story.progress(has_set({ "psy_installation_defended" }))
	H.eq(m.ms.done, 1)
	-- Operation Afterglow: the late delivery branch
	local o = bzm_story.progress(has_set({ "degtyarev_further_cooperation_undercover_agent_bad_reward", "degtyarev_further_cooperation_final_bad" }))
	H.eq(o.oa.done, 2)
	-- Living Legend: the doctor's PDA instead of talking to the doctor
	local l = bzm_story.progress(has_set({ "lttz_ll_visit_agro_ug_task" }))
	H.eq(l.ll.done, 1)
	-- Living Legend: the answers from Strelok
	local a = bzm_story.progress(has_set({ "living_legend_strelok_answers" }))
	H.eq(a.ll.done, 1)
	H.eq(bzm_story.total_steps(), 50)
end

function T.steps_needing_several_infos_need_all_of_them()
	local p = bzm_story.progress(has_set({ "greh_castigator_1_dead", "greh_castigator_2_dead", "greh_castigator_3_dead" }))
	H.eq(p.ms.done, 0)
	p = bzm_story.progress(has_set({ "greh_castigator_1_dead", "greh_castigator_2_dead", "greh_castigator_3_dead", "stalker_rogue_mortal_sin_warfare" }))
	H.eq(p.ms.done, 1)
end

function T.finished_when_the_last_step_is_done()
	local p = bzm_story.progress(has_set({ "operation_afterglow_complete" }))
	H.eq(p.oa.finished, true)
	H.eq(p.oa.done, 1)
end

function T.update_reports_each_step_once_with_its_day()
	local run = {}
	local r = bzm_story.update(run, has_set({ "degtyarev_transmission" }), 12)
	H.eq(#r.steps, 1)
	H.eq(r.steps[1].line, "oa")
	H.eq(r.steps[1].index, 1)
	H.eq(r.steps[1].title, "lttz_oa_encrypted_transmission_name")
	H.eq(run.story.oa[1], 12)
	r = bzm_story.update(run, has_set({ "degtyarev_transmission", "degtyarev_rally_point_pda" }), 14)
	H.eq(#r.steps, 1)
	H.eq(run.story.oa[2], 14)
	H.eq(run.story.oa[1], 12, "first day kept")
	H.eq(bzm_story.total_done(run), 2)
	H.eq(bzm_story.total_done(bzm_story.progress(has_set({ "degtyarev_transmission" }))), 1)
end

function T.every_step_has_a_title_and_a_condition()
	for _, l in ipairs(bzm_story.LINES) do
		for i, s in ipairs(l.steps) do
			H.ok(type(s.title) == "string" and s.title ~= "", l.key .. " step " .. i)
			H.ok((s.all and #s.all > 0) or (s.any and #s.any > 0), l.key .. " step " .. i)
		end
	end
end

function T.step_names_drop_the_storyline_prefix_the_game_already_has()
	local tr = function(id)
		if id == "ui_bzm_story_ll" then return "Living Legend" end
		if id == "lttz_ll_breakthrough_task_name" then return "Living Legend: Breakthrough" end
		if id == "lttz_oa_report_name" then return "Report" end
		return id
	end
	H.eq(bzm_story.step_name(tr, "ll", "lttz_ll_breakthrough_task_name"), "Breakthrough")
	H.eq(bzm_story.step_name(tr, "oa", "lttz_oa_report_name"), "Report")
	H.eq(bzm_story.step_name(tr, "zz", "x"), "x")
end

return T
